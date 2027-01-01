// SPDX-License-Identifier: GPL-2.0-or-later
#include "lincity/init_game.hpp"
#include "lincity/modules/all_modules.hpp"
#include "lincity/world.hpp"
#include "lincity/freight.hpp"
#include "lincity/terrain.hpp"
#include <iostream>
#include <stdexcept>
static void need(bool b,const char*m){if(!b)throw std::runtime_error(m);}
static void marketFreight() {
  auto w = new_barren_city(60);
  w->total_money = 500000;
  w->tech_level = 0;
  w->buildConstruction(warehouseConstructionGroup,{5,5});
  w->buildConstruction(marketConstructionGroup,{9,5});
  w->buildConstruction(residenceLLConstructionGroup,{13,5});
  auto* warehouse = w->map({5,5})->reportingConstruction;
  auto* market = w->map({9,5})->reportingConstruction;
  auto* home = w->map({13,5})->reportingConstruction;
  warehouse->commodityCount[STUFF_FOOD] = 10000;
  market->commodityCount[STUFF_LABOR] = 500;
  distributeWarehouseFreight(*w);
  need(warehouse->commodityCount[STUFF_FOOD] == 10000,"warehouse shipped across a disconnected network");
  need(w->freightDiagnostics.connected==0 && w->freightDiagnostics.byRoute[STUFF_FOOD]==0,"disconnected freight telemetry incorrect");
  for(int x=5;x<=10;++x)w->buildConstruction(trackConstructionGroup,{x,7});
  for(int day=0;day<12;++day) {
    distributeWarehouseFreight(*w);
    need(w->freightDiagnostics.connected==1 && w->freightDiagnostics.routeUsed[STUFF_FOOD]<=w->freightDiagnostics.routeCapacity[STUFF_FOOD],"freight capacity telemetry incorrect");
    market->update();
  }
  need(warehouse->commodityCount[STUFF_FOOD] < 10000
    && market->commodityCount[STUFF_FOOD] > 0 && home->commodityCount[STUFF_FOOD] > 0,
    "warehouse stock did not flow through a nearby market to housing");
  need(warehouse->commodityCount[STUFF_FOOD] + market->commodityCount[STUFF_FOOD]
    + home->commodityCount[STUFF_FOOD] == 10000,"market trade did not conserve stock");
}

static void dailyLabor() {
  auto w=new_barren_city(60);
  w->total_money=500000;
  w->tech_level=MAX_TECH_LEVEL;
  w->buildConstruction(marketConstructionGroup,{8,5});
  w->buildConstruction(busStopGroup,{12,5});
  auto* market=static_cast<Market*>(w->map({8,5})->reportingConstruction);
  auto* stop=static_cast<TransitFacility*>(w->map({12,5})->reportingConstruction);
  market->commodityCount[STUFF_LABOR]=market->labor+100;
  stop->commodityCount[STUFF_LABOR]=0;
  need(CityEvolution::dailyNeed(*stop,STUFF_LABOR)==2,"station daily labor requirement missing");
  const int initial=market->commodityCount[STUFF_LABOR];
  // Markets already have local partnerships, including a nearby bus stop.
  const auto saved=stop->commodityCount[STUFF_LABOR];
  distributeMarketLabor(*w);
  need(stop->commodityCount[STUFF_LABOR]==saved+2,"market did not prioritize bus staffing");
  need(market->commodityCount[STUFF_LABOR]+stop->commodityCount[STUFF_LABOR]==initial,"local labor not conserved");
  need(CityEvolution::laborReadiness(*w)==1000,"daily labor readiness incorrectly counts storage");
}
static void oreFreight() {
  auto w = new_barren_city(70);
  w->total_money = 500000;
  w->tech_level = MAX_TECH_LEVEL;
  w->map({3,3})->ore_reserve=MIN_ORE_RESERVE_FOR_MINE;
  w->buildConstruction(oremineConstructionGroup,{3,3});
  w->buildConstruction(warehouseConstructionGroup,{22,5});
  w->buildConstruction(marketConstructionGroup,{43,5});
  w->buildConstruction(potteryConstructionGroup,{56,5});
  for(int x=3;x<=44;++x) w->buildConstruction(trackConstructionGroup,{x,7});
  auto* mine=w->map({3,3})->construction;
  auto* store=w->map({22,5})->construction;
  auto* market=static_cast<Market*>(w->map({43,5})->construction);
  auto* pottery=w->map({56,5})->construction;
  mine->commodityCount[STUFF_ORE]=85000;
  market->commodityCount[STUFF_LABOR]=500;
  market->commodityRuleCount[STUFF_ORE].take=false;
  distributeWarehouseFreight(*w);
  need(store->commodityCount[STUFF_ORE]>0 && market->commodityCount[STUFF_ORE]==0,
       "warehouse did not collect ore or ignored the market receive rule");
  market->commodityRuleCount[STUFF_ORE].take=true;
  for(int day=0;day<12;++day) {
    distributeWarehouseFreight(*w);
    market->update();
  }
  need(pottery->commodityCount[STUFF_ORE]>0,"road warehouse and market did not supply the pottery");
  need(mine->commodityCount[STUFF_ORE]+store->commodityCount[STUFF_ORE]
       +market->commodityCount[STUFF_ORE]+pottery->commodityCount[STUFF_ORE]==85000,
       "warehouse freight did not conserve ore");
  w->bulldozeArea({34,7});
  int marketStock=market->commodityCount[STUFF_ORE];
  distributeWarehouseFreight(*w);
  need(market->commodityCount[STUFF_ORE]==marketStock,"freight crossed a severed track");
}

static void brushAndMigration() {
  auto w=new_barren_city(60);
  w->total_money=500000;
  w->map.reliefEnabled=true;
  int cost=0;
  const int money=w->total_money;
  need(Terrain::brush(*w,{20,20},Terrain::Edit::Raise,5,false,cost).empty() &&
       cost==25*Terrain::editCost && w->total_money==money &&
       w->map({20,20})->relief==0,"brush preview must be non-mutating");
  need(Terrain::brush(*w,{20,20},Terrain::Edit::Raise,5,true,cost).empty() &&
       w->total_money==money-cost,"wrong brush charge");
  for(int x=18;x<=22;++x) for(int y=18;y<=22;++y)
    need(w->map({x,y})->relief==1,"incorrect brush footprint");
  const auto cash=w->total_money;
  need(!Terrain::brush(*w,{20,20},Terrain::Edit::Raise,5,true,cost).empty() &&
       w->total_money==cash,"steep brush charged cash");
  w->buildConstruction(trackConstructionGroup,{30,30});
  const int before=w->total_money;
  need(!Terrain::brush(*w,{30,30},Terrain::Edit::Raise,3,true,cost).empty() &&
       w->total_money==before && w->map({29,29})->relief==0,"partial blocked brush");
  w->buildConstruction(residenceLLConstructionGroup,{5,5});
  auto* home=static_cast<Residence*>(w->map({5,5})->construction);
  home->local_population=40;home->commodityCount[STUFF_FOOD]=100;home->commodityCount[STUFF_WATER]=100;
  w->buildConstruction(organic_farmConstructionGroup,{10,10});
  w->map({10,10})->construction->commodityCount[STUFF_LABOR]=0;
  w->total_time=NUMOF_DAYS_IN_MONTH;w->people_pool=0;w->evolution.approval=75;
  w->evolution.attractResidents(*w);
  need(w->people_pool>0,"qualified city did not attract residents");
  const int migrants=w->people_pool;
  w->evolution.approval=59;
  w->evolution.attractResidents(*w);
  need(w->people_pool==migrants,"low approval attracted migrants");
}
int main() try {
  initializeModules();
  marketFreight(); dailyLabor(); oreFreight(); brushAndMigration();
  std::cout<<"PASS Preview 41 Hotfix 2 freight, labor, migration and atomic terrain brush\n";
  return 0;
} catch(const std::exception& e) {
  std::cerr<<e.what()<<"\n";return 1;
}

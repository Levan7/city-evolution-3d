// SPDX-License-Identifier: GPL-2.0-or-later
#include <algorithm>
#include <filesystem>
#include <iostream>
#include <stdexcept>

#include "lincity/freight.hpp"
#include "lincity/init_game.hpp"
#include "lincity/modules/all_modules.hpp"
#include "lincity/modules/river_industries.hpp"
#include "lincity/road_power.hpp"

namespace {
void check(bool condition, const char* reason) {
  if(!condition) throw std::runtime_error(reason);
}

Construction& build(World& world, int group, MapPoint place) {
  auto* spec = ConstructionGroup::getConstructionGroup(group);
  check(spec != nullptr, "Missing construction registration");
  world.buildConstruction(*spec, place);
  auto* building = world.map(place)->construction;
  check(building && building->constructionGroup->group == group, "Construction wasn't placed");
  return *building;
}

void testTourism(const std::filesystem::path& path) {
  auto w = new_barren_city(60);
  w->tech_level=MAX_TECH_LEVEL;
  w->total_money=1000000;
  auto& ski=build(*w,GROUP_SKI_RESORT,{10,10});
  auto& golf=build(*w,GROUP_GOLF_COURSE,{16,10});
  auto& hall=build(*w,GROUP_CONCERT_HALL,{22,10});
  auto& hotel=build(*w,GROUP_HOTEL,{28,10});
  auto& museum=build(*w,GROUP_MUSEUM,{32,10});
  for(auto* venue : {&ski,&golf,&hall,&hotel,&museum}) {
    for(Commodity item : {STUFF_LABOR,STUFF_FOOD,STUFF_GOODS,STUFF_WATER,STUFF_LOVOLT})
      venue->commodityCount[item]=venue->constructionGroup->commodityRuleCount[item].maxload;
    venue->update();
  }
  updateRegionalEconomy(*w);
  check(!w->evolution.visitorDemand,"Isolated attractions generated demand");
  for(int x=8;x<=36;++x) build(*w,GROUP_ROAD,{x,9});
  hotel.update();
  check(!static_cast<RiverIndustry&>(hotel).operating,"Hotel opened without demand");
  const auto cash=w->total_money;
  const auto receipts=w->civic.monthToDate.revenue;
  for(auto* venue : {&ski,&golf,&hall,&museum}) venue->update();
  updateRegionalEconomy(*w);
  check(w->evolution.tourismProviders==4 && w->evolution.visitorDemand==10,"Winter visitor calculation");
  hotel.update();
  check(w->total_money-cash==55+18+30+20+56 && w->total_money-cash==w->civic.monthToDate.revenue-receipts,
        "Service receipts did not reach treasury and ledger");
  check(golf.commodityCount[STUFF_WATER]==1450 && hall.commodityCount[STUFF_WASTE]==3,"Tourism supply chain");
  w->total_time=500;
  ski.commodityCount[STUFF_LABOR]=0;
  ski.update();
  updateRegionalEconomy(*w);
  check(w->evolution.visitorDemand==8,"Summer golf bonus or closed resort demand");
  const int before=w->total_money;
  golf.update();
  check(w->total_money-before==46,"Summer golf revenue");
  golf.flags|=FLAG_EVACUATE;
  hall.commodityCount[STUFF_WASTE]=hall.constructionGroup->commodityRuleCount[STUFF_WASTE].maxload;
  hall.update();
  updateRegionalEconomy(*w);
  check(w->evolution.visitorDemand==2,"Closed and evacuated venues still attract visitors");
  w->evolution.seasonClock=5*CityEvolution::hourMs+333;
  w->evolution.seasonChoice=3;
  w->save(path);
  auto loaded=World::load(path);
  for(auto* venue : {&ski,&golf,&hall,&hotel,&museum})
    check(loaded->map(venue->point)->getGroup()==venue->constructionGroup->group,"Venue save identity");
  check(loaded->evolution.seasonClock==w->evolution.seasonClock && loaded->evolution.displaySeason()==3,
        "Season timer and preference must survive save/load");
  std::filesystem::remove(path);
}
}

int main() {
  initializeModules();
  CityEvolution cycle;
  const unsigned hour=CityEvolution::hourMs;
  for(int round=0;round<3;++round) for(int season : {1,2,3,0}) {
    check(cycle.displaySeason()==season,"automatic season order");
    cycle.advanceSeasons((round ? 2 : 1)*hour-1);
    check(cycle.displaySeason()==season,"season ended early");
    cycle.advanceSeasons(1);
  }
  const int savedClock=cycle.seasonClock;
  cycle.setHolidaySnow(true);
  cycle.advanceSeasons(hour);
  check(cycle.displaySeason()==0 && cycle.currentWeather()==4,"holiday override");
  cycle.setHolidaySnow(false);
  cycle.seasonChoice=3;
  cycle.advanceSeasons(hour);
  check(cycle.seasonClock==savedClock && cycle.displaySeason()==3,"manual and holiday pause Auto");
  cycle.seasonChoice=-1;
  check(cycle.displaySeason()==1,"auto season resume");
  testTourism("preview40-check.scn.gz");
  std::cout << "PASS seasons, tourism, hotel revenue and save/load\n";
}

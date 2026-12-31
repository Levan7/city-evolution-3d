// SPDX-License-Identifier: GPL-2.0-or-later
// Each buildable group gets a real native world, its actual constructor, and
// a simulation tick. This is a smoke test, not a full production-chain proof.
#include "lincity/init_game.hpp"
#include "lincity/modules/all_modules.hpp"
#include "lincity/modules/river_industries.hpp"
#include "lincity/world.hpp"
#include "lincity/lin-city.hpp"
#include <iostream>
#include <cstdlib>
int main() {
 initializeModules();
 int passed=0,failed=0;
 for(int id:{4,36,37,38,39,40,64,65,66,101,102,103,104,106,6,5,41,53,54,79,93,94,95,96,26,13,30,22,31,63,70,88,89,7,11,85,55,56,9,57,60,58,61,59,17,51,71,87,1,10,2,3,24,74,49,82,83,8,15,97,98,29,27,28,12,18,52,67,68,69,72,73,86,99,100,19,16,20,14,75,80,81,84,25,23,62,76,77,78,90,91,92,105,107,108,109,110,111,112,113,114,115,116,117}) {
  try {
   std::srand(4137);
   auto w=new_barren_city(50);
   w->total_money=100000000;
   w->tech_level=id==GROUP_GOTHIC_HOME?MAX_TECH_LEVEL/10:MAX_TECH_LEVEL;
   auto* group=ConstructionGroup::getConstructionGroup(id);
   if(!group) throw std::runtime_error("group unregistered");
   if(id==GROUP_UNIVERSITY || id==GROUP_TECH_CAMPUS || id==GROUP_UNIVERSITY_CAMPUS) {
    for(int x:{2,5,8,11}) w->buildConstruction(schoolConstructionGroup,{x,2});
    if(id!=GROUP_UNIVERSITY) w->buildConstruction(universityConstructionGroup,{15,2});
   }
   if(id==GROUP_CAFE || id==GROUP_FOODHALL) {
    for(int y:{2,6}) for(int x:{2,6,10,14})
      w->buildConstruction(residenceLLConstructionGroup,{x,y});
   }
   if(id==GROUP_HOSPITAL) w->buildConstruction(healthCentreConstructionGroup,{2,2});
   if(id==GROUP_COALMINE) w->do_coal_survey();
   if(isDepositIndustry(id)) surveyDeposit(*w,id);
   for(auto& tile:w->map) {
    tile.coal_reserve=100;
    if(tile.point.y>=35 && w->map.is_visible(tile.point)) {
     tile.setTerrain(GROUP_WATER);
     tile.flags|=FLAG_IS_RIVER;
    }
    if(tile.point==MapPoint(20,20)) {
     tile.goldDeposit=true;
     tile.oilDeposit=true;
    }
   }
   Message::ptr reason;
   if(!group->can_build(*w,reason)) throw std::runtime_error(reason?reason->str():"locked");
   bool built=false;
   for(int y=10;y<35 && !built;y++) for(int x=1;x<49 && !built;x++) {
    MapPoint p(x,y);
    if(!group->can_build_here(*w,p,reason)) continue;
    if(id==GROUP_CABLE_TRACK) {
     if(!w->transit.placeCable(*w,p)) continue;
    } else if(id==GROUP_METRO_TRACK || id==GROUP_ELEVATED_TRACK) {
     if(!w->transit.place(*w,p,id==GROUP_ELEVATED_TRACK)) continue;
    } else {
     w->buildConstruction(*group,p);
     auto* b=w->map(p)->reportingConstruction;
     if(!b || b->constructionGroup->group!=id) throw std::runtime_error("placed group differs");
     for(Commodity c=STUFF_INIT;c<STUFF_COUNT;++c) {
      const auto rule=group->commodityRuleCount[c];
      if(rule.take) b->commodityCount[c]=rule.maxload/2;
     }
    }
    built=true;
   }
   if(!built) throw std::runtime_error(reason?reason->str():"no valid fixture site");
   w->do_time_step();
   ++passed;
   std::cout<<"PASS "<<id<<" "<<group->name<<" size="<<int(group->size)<<" tech="<<100.0*group->tech/MAX_TECH_LEVEL<<" cost="<<group->getCosts(*w)<<"\n";
  } catch(const Message::Exception& e) {
   ++failed; std::cout<<"FAIL "<<id<<" "<<e.getMessage()->str()<<"\n";
  } catch(const std::exception& e) {
   ++failed; std::cout<<"FAIL "<<id<<" "<<e.what()<<"\n";
  }
 }
 std::cout<<"Catalogue smoke "<<passed<<" passed, "<<failed<<" failed\n";
 return failed?1:0;
}

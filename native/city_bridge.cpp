// SPDX-License-Identifier: GPL-2.0-or-later

#include "lincity/facility_upkeep.hpp"
#include "binding.hpp"
#include "lincity-ng/Mps.hpp"
#include "lincity/init_game.hpp"
#include "lincity/terrain.hpp"
#include "lincity/modules/civic_buildings.hpp"
#include "lincity/groups.hpp"
#include "lincity/modules/all_modules.hpp"
#include "lincity/traffic_era.hpp"
#include "lincity/street_routes.hpp"
#include "lincity/sustainable.hpp"
#include "lincity/modules/river_industries.hpp"
#include "lincity/road_power.hpp"
#include "rail_visual.hpp"
#include "visual/MarineVisual.hpp"
#include "visual/CityNews.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <ctime>
#include <cstdlib>
#include <map>
#include <numeric>
#include <iterator>
#include <utility>
#include <vector>
#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#endif

using namespace godot;

namespace {
String gd(const std::string& text) { return String(text.c_str()); }
std::string utf8(const String& text) { return text; }
MapPoint point(Vector2i p) { return {p.x, p.y}; }

std::filesystem::path path_for(const String& path) {
    return std::filesystem::u8path(utf8(path));
}

ConstructionGroup* tool_group(int id) {
    if (id <= 0 || id >= NUM_OF_GROUPS || id == GROUP_FIRE || id == GROUP_SHANTY ||
        id == GROUP_WATER || GROUP_IS_BARE(id) ||
        id == GROUP_TRACK_BRIDGE || id == GROUP_ROAD_BRIDGE || id == GROUP_RAIL_BRIDGE)
        return nullptr;
    return ConstructionGroup::getConstructionGroup(id);
}

String message_text(Message::ptr message) {
    if (!message) return {};
    if (const auto build = dynamic_message_cast<CannotBuildMessage>(message)) {
        if (auto reason = build->getReason()) return gd(reason->str());
    }
    return gd(message->str());
}

bool port_product(int product) {
    return product >= STUFF_INIT && product < STUFF_COUNT &&
           portConstructionGroup.commodityRates.count(static_cast<Commodity>(product)) != 0;
}
} // namespace

namespace godot {
class CityEvolutionEngine : public RefCounted {
    GDCLASS(CityEvolutionEngine, RefCounted)

    static inline std::map<const ResourceGroup*, int> resource_ids;
    static inline std::map<std::string, int> extra_art;
    std::unique_ptr<World> world;
    bool season_running = true;
    unsigned long animation_ms = 0;

    struct StreetActor {
        std::vector<MapPoint> path;
        double progress;
        int step;
        unsigned appearance;
        bool vehicle;
        int wait = 0;
    };
    std::vector<StreetActor> street_actors;
    unsigned long street_refresh_at = 0;
    bool street_traffic = true;

    struct RiverBoat {
        std::string asset;
        std::vector<MapPoint> path;
        MapPoint dock;
        int group, tile_ms, dock_ms, far_ms, width, offset;
        bool fishing, ocean;
    };
    std::vector<RiverBoat> river_boats;
    unsigned long river_refresh_at = 0;

    void refresh_river_routes() {
        if (animation_ms < river_refresh_at) return;
        river_refresh_at = animation_ms + 20000;
        river_boats.clear();
        const auto add = [&](std::vector<MapPoint> path, MapPoint dock, int group, const char* asset,
                             int tile_ms, int dock_ms, int far_ms, int width, bool fishing, bool ocean) {
            if (path.size()<2 || river_boats.size()>=28) return false;
            const int offset=(path.front().x*1937+path.front().y*3671)%90000;
            river_boats.push_back({asset,std::move(path),dock,group,tile_ms,dock_ms,far_ms,width,offset,fishing,ocean});
            return true;
        };
        const int n=world->map.len();
        for(int region=1;region<=3;++region) {
            const int row=n*region/4;
            MapPoint start{-1,-1};
            for(int y=row;y<std::min(n-1,row+9)&&start.x<0;++y)
                for(int x=1;x<n-1;++x)
                    if(openBoatWater(*world,{x,y})) {start={x,y};break;}
            if(start.x>=0) add(waterRoute(*world,start,{-1,-1},24,true),{},0,"Actor/cabin-launch",1450,1000,1500,51,false,false);
        }
        // Fishing grounds and birds are scenic only, not additional commodity production.
        for(int region=1;region<=3;++region) {
            const int center=n*region/4;
            MapPoint start{-1,-1};
            for(int i=-8;i<=8&&start.x<0;++i)
                for(auto edge:{MapPoint(center+i,n-2),MapPoint(center+i,1),MapPoint(1,center+i),MapPoint(n-2,center+i)}) {
                    if(!coastalOpening(*world,edge))continue;
                    const auto inland=edge.y==n-2?edge.n(2):edge.y==1?edge.s(2):edge.x==1?edge.e(2):edge.w(2);
                    if(openBoatWater(*world,inland)){start=inland;break;}
                }
            if(start.x>=0) add(waterRoute(*world,start,{-1,-1},6,true),{},0,"Actor/fishing-skiff",2000,18000,26000,42,true,false);
        }
        int freighters=0;
        for(const auto* building:world->map.constructions) {
            if(building->isDead()||river_boats.size()>=28) continue;
            const int group=building->constructionGroup->group;
            if(group!=GROUP_PORT && group!=GROUP_FISHERY)continue;
            if(group==GROUP_PORT && freighters>=4)continue;
            for(auto dock:shorelineWater(*world,building->point,building->constructionGroup->size)) {
                if(group==GROUP_PORT) {
                    if(add(coastalWaterRoute(*world,dock),building->point,group,"Actor/coastal-freighter",1800,9000,12000,126,false,true)){++freighters;break;}
                } else if(add(waterRoute(*world,dock,{-1,-1},8,true),building->point,group,"Actor/fishing-skiff",1900,4500,24000,42,true,false))break;
            }
        }
    }

    // Native transport topology drives both mesh profiles and actor elevation.
    int bridge_approaches(MapPoint p) const {
        if(!world->map.is_inside(p))return 0;
        const auto* t=world->map(p);
        if(!t->is_transport() || t->is_water())return 0;
        int mask=0, bit=1;
        for(auto q:{p.e(),p.s(),p.w(),p.n()}) {
            if(world->map.is_inside(q)) {
                const auto* next=world->map(q);
                if(next->is_water() && next->is_transport())mask|=bit;
            }
            bit<<=1;
        }
        return mask;
    }

    mutable PackedByteArray normal_map_cache;
    mutable int64_t normal_map_generation=0;
    void reset_animation() {
        normal_map_cache=PackedByteArray();
        ++normal_map_generation;
        animation_ms = 0;
        street_actors.clear();
        street_refresh_at = 0;
        river_boats.clear();
        river_refresh_at = 0;
    }

    std::vector<MapPoint> visual_street_route(MapPoint start, unsigned seed) const {
        return continueStreetTrip(*world,start,seed);
    }
    // Vehicles occupy directed lanes, so opposing traffic can pass. A
    // follower must wait until the next segment has enough separation.
    bool lane_busy(MapPoint from, MapPoint to, const StreetActor* self) const {
        for (const auto& a : street_actors) {
            if (&a == self || !a.vehicle || a.step+1 >= int(a.path.size())) continue;
            if (a.path[a.step] == from && a.path[a.step+1] == to && a.progress < 0.68)
                return true;
        }
        return false;
    }
    void advance_streets(int elapsed) {
        for (auto& traveler : street_actors) {
            if (traveler.step+1 >= int(traveler.path.size())) continue;
            const auto here = traveler.path[traveler.step], there = traveler.path[traveler.step+1];
            if (!isStreetTile(*world, here) || !isStreetTile(*world, there)) {
                // Preserve an actor on surviving road when its route is edited.
                const auto start = isStreetTile(*world, here) ? here : there;
                auto route = visual_street_route(start, traveler.appearance);
                if (route.empty()) { traveler.path.clear(); continue; }
                route.insert(route.begin(), start);
                traveler.path = std::move(route); traveler.step = 0; traveler.progress = 0;
                continue;
            }
            const bool motor = TrafficEra::motorVehicle(world->tech_level, MAX_TECH_LEVEL, traveler.appearance);
            const double congestion = traveler.vehicle ? 1.0+std::min(1.0,world->transit.roadTripsAt(here,world->map.len())/6000.0) : 1.0;
            double next = traveler.progress + elapsed / ((traveler.vehicle ? (motor ? 1150.0 : 1700.0) : 2700.0)*congestion);
            if (traveler.vehicle) for (const auto& other : street_actors) {
                if (&other == &traveler || !other.vehicle || other.step+1 >= int(other.path.size())) continue;
                if (other.path[other.step] == here && other.path[other.step+1] == there && other.progress > traveler.progress)
                    next = std::min(next, std::max(traveler.progress, other.progress-0.62));
            }
            if (traveler.vehicle && next > 0.53 && traveler.progress <= 0.53) {
                for (const auto& other : street_actors) {
                    if (&other==&traveler || !other.vehicle || other.step+1>=int(other.path.size())) continue;
                    const auto a=other.path[other.step], b=other.path[other.step+1];
                    const bool opposite = (a.x-there.x == there.x-here.x && a.y-there.y == there.y-here.y);
                    const bool exiting = a==there && b!=here && other.progress<0.62;
                    const bool competing = b==there && a!=here && !opposite &&
                        (other.progress>0.53 || (other.progress>=0.50 && other.appearance<traveler.appearance));
                    if(exiting || competing) { next=0.53; break; }
                }
            }
            if (next < 1.0) {
                traveler.wait = next <= traveler.progress ? traveler.wait + elapsed : 0;
                traveler.progress = next; continue;
            }
            // At trip ends or a removed road ahead, turn back over the
            // still connected route. No deletion merely for reaching an end.
            bool turn = traveler.step+2 >= int(traveler.path.size()) ||
                !isStreetTile(*world, traveler.path[traveler.step+2]);
            const auto target = turn ? here : traveler.path[traveler.step+2];
            if (traveler.vehicle && lane_busy(there, target, &traveler)) {
                traveler.progress = 0.99; traveler.wait += elapsed; continue;
            }
            traveler.wait = 0;
            traveler.progress = std::min(0.15, next-1.0);
            if (turn) {
                traveler.path.resize(traveler.step+2);
                std::reverse(traveler.path.begin(), traveler.path.end());
                traveler.step = 0;
            } else ++traveler.step;
        }
        street_actors.erase(std::remove_if(street_actors.begin(), street_actors.end(), [&](const auto& a) {
            return a.step+1 >= int(a.path.size()) ||
                (a.vehicle ? !street_traffic : !world->evolution.pedestrians);
        }), street_actors.end());
    }

    void refresh_streets(Rect2i region) {
        if (animation_ms < street_refresh_at || (!street_traffic && !world->evolution.pedestrians)) return;
        street_refresh_at = animation_ms + 5000;
        // Recycle only actors far outside the current view, not at a road end.
        const Rect2i nearby(region.position.x-24,region.position.y-24,region.size.x+48,region.size.y+48);
        street_actors.erase(std::remove_if(street_actors.begin(), street_actors.end(), [&](const auto& a) {
            const auto p = a.path[a.step]; return !nearby.has_point({p.x,p.y});
        }), street_actors.end());
        std::vector<MapPoint> streets;
        for (int y = region.position.y; y < region.get_end().y; ++y)
            for (int x = region.position.x; x < region.get_end().x; ++x)
                if (isStreetTile(*world, {x, y})) streets.emplace_back(x, y);
        if (streets.empty()) return;
        const size_t target = std::min<size_t>(96, streets.size() / 3 + 1 + std::min<size_t>(std::max(0,world->evolution.visitorDemand),streets.size()/4));
        // Allocate street life by category, rather than seed % 3. The
        // correlated seed could fill every slot with pedestrians before the
        // first vehicle candidate, leaving a village permanently horse-free.
        const bool walkers = world->evolution.pedestrians;
        const size_t vehicle_goal = !street_traffic ? 0 : !walkers ? target :
            target >= 2 ? std::max<size_t>(1,target/3) : 0;
        const size_t walker_goal = target-vehicle_goal;
        size_t vehicles = std::count_if(street_actors.begin(),street_actors.end(),
            [](const auto& a){return a.vehicle;});
        // Make space when a previously switched-off category is re-enabled.
        if (street_traffic && walkers && street_actors.size()>=target) {
            const bool need_vehicle=vehicle_goal>0 && vehicles==0;
            const bool need_walker=walker_goal>0 && vehicles==street_actors.size();
            if(need_vehicle || need_walker) {
                auto it=std::find_if(street_actors.rbegin(),street_actors.rend(),
                    [&](const auto& a){return a.vehicle==need_walker;});
                if(it!=street_actors.rend()) {
                    if(it->vehicle) --vehicles;
                    street_actors.erase(std::next(it).base());
                }
            }
        }
        for (size_t i = 0; i < target*3 && street_actors.size() < target; ++i) {
            const unsigned seed = static_cast<unsigned>(i * 2246822519U + animation_ms * 2654435761U);
            const auto position = streets[seed % streets.size()];
            const size_t pedestrians=street_actors.size()-vehicles;
            const bool vehicle=vehicles<vehicle_goal && (pedestrians>=walker_goal || i%3==0);
            if (std::any_of(street_actors.begin(), street_actors.end(), [&](const auto& actor) {
                return actor.path[actor.step] == position || actor.path[actor.step+1] == position;
            })) continue;
            auto route = visual_street_route(position, seed);
            if (route.empty() || (vehicle && lane_busy(position,route.front(),nullptr))) continue;
            route.insert(route.begin(), position);
            street_actors.push_back({std::move(route), 0.0, 0, seed, vehicle});
            if(vehicle) ++vehicles;
        }
    }

    int resource_id(const ResourceGroup* group) const {
        const auto it = resource_ids.find(group);
        return it == resource_ids.end() ? -1 : it->second;
    }

    Construction* at(Vector2i location) const {
        if (!world || !world->map.is_inside(point(location))) return nullptr;
        return world->map(point(location))->reportingConstruction;
    }

public:
    static void _bind_methods() {
        ClassDB::bind<&CityEvolutionEngine::market_trade>("market_trade", &CityEvolutionEngine::market_trade);
        ClassDB::bind<&CityEvolutionEngine::property_sites>("property_sites", &CityEvolutionEngine::property_sites);
        ClassDB::bind<&CityEvolutionEngine::redevelop>("redevelop", &CityEvolutionEngine::redevelop);
        ClassDB::bind<&CityEvolutionEngine::cabinet>("cabinet", &CityEvolutionEngine::cabinet);
        ClassDB::bind<&CityEvolutionEngine::boat_tiles>("boat_tiles", &CityEvolutionEngine::boat_tiles);
        ClassDB::bind<&CityEvolutionEngine::rail_tiles>("rail_tiles", &CityEvolutionEngine::rail_tiles);
        ClassDB::bind<&CityEvolutionEngine::bridge_height_mm>("bridge_height_mm", &CityEvolutionEngine::bridge_height_mm);
        ClassDB::bind<&CityEvolutionEngine::city_news>("city_news", &CityEvolutionEngine::city_news);
        ClassDB::bind<&CityEvolutionEngine::scene_cells>("scene_cells", &CityEvolutionEngine::scene_cells);
        ClassDB::bind<&CityEvolutionEngine::register_art>("register_art", &CityEvolutionEngine::register_art);
        ClassDB::bind<&CityEvolutionEngine::new_world>("new_city", &CityEvolutionEngine::new_world);
        ClassDB::bind<&CityEvolutionEngine::new_world_relief>("new_city_relief", &CityEvolutionEngine::new_world_relief);
        ClassDB::bind<&CityEvolutionEngine::relief_cells>("relief_cells", &CityEvolutionEngine::relief_cells);
        ClassDB::bind<&CityEvolutionEngine::relief_mesh>("relief_mesh", &CityEvolutionEngine::relief_mesh);
        ClassDB::bind<&CityEvolutionEngine::terrain_height_mm>("terrain_height_mm", &CityEvolutionEngine::terrain_height_mm);
        ClassDB::bind<&CityEvolutionEngine::grade_routes>("grade_routes", &CityEvolutionEngine::grade_routes);
        ClassDB::bind<&CityEvolutionEngine::load_city>("load_city", &CityEvolutionEngine::load_city);
        ClassDB::bind<&CityEvolutionEngine::save_city>("save_city", &CityEvolutionEngine::save_city);
        ClassDB::bind<&CityEvolutionEngine::coverage>("coverage", &CityEvolutionEngine::coverage);
        ClassDB::bind<&CityEvolutionEngine::catalogue>("catalogue", &CityEvolutionEngine::catalogue);
        ClassDB::bind<&CityEvolutionEngine::freight_report>("freight_report", &CityEvolutionEngine::freight_report);
        ClassDB::bind<&CityEvolutionEngine::terrain_brush>("terrain_brush", &CityEvolutionEngine::terrain_brush);
        ClassDB::bind<&CityEvolutionEngine::build_check>("build_check", &CityEvolutionEngine::build_check);
        ClassDB::bind<&CityEvolutionEngine::edit_tile>("edit_tile", &CityEvolutionEngine::edit_tile);
        ClassDB::bind<&CityEvolutionEngine::advance>("advance", &CityEvolutionEngine::advance);
        ClassDB::bind<&CityEvolutionEngine::take_messages>("take_messages", &CityEvolutionEngine::take_messages);
        ClassDB::bind<&CityEvolutionEngine::snapshot>("snapshot", &CityEvolutionEngine::snapshot);
        ClassDB::bind<&CityEvolutionEngine::inspect_tile>("inspect_tile", &CityEvolutionEngine::inspect_tile);
        ClassDB::bind<&CityEvolutionEngine::render_tiles>("render_tiles", &CityEvolutionEngine::render_tiles);
        ClassDB::bind<&CityEvolutionEngine::map_overlay>("map_overlay", &CityEvolutionEngine::map_overlay);
        ClassDB::bind<&CityEvolutionEngine::map_revision>("map_revision", &CityEvolutionEngine::map_revision);
        ClassDB::bind<&CityEvolutionEngine::analysis_overlay>("analysis_overlay", &CityEvolutionEngine::analysis_overlay);
        ClassDB::bind<&CityEvolutionEngine::minimap>("minimap", &CityEvolutionEngine::minimap);
        ClassDB::bind<&CityEvolutionEngine::resident_count>("resident_count", &CityEvolutionEngine::resident_count);
        ClassDB::bind<&CityEvolutionEngine::set_policy>("set_policy", &CityEvolutionEngine::set_policy);
        ClassDB::bind<&CityEvolutionEngine::set_mayor_zone>("set_mayor_zone", &CityEvolutionEngine::set_mayor_zone);
        ClassDB::bind<&CityEvolutionEngine::set_focus>("set_focus", &CityEvolutionEngine::set_focus);
        ClassDB::bind<&CityEvolutionEngine::rename_city>("rename_city", &CityEvolutionEngine::rename_city);
        ClassDB::bind<&CityEvolutionEngine::sidebar_report>("sidebar_report", &CityEvolutionEngine::sidebar_report);
        ClassDB::bind<&CityEvolutionEngine::districts>("districts", &CityEvolutionEngine::districts);
        ClassDB::bind<&CityEvolutionEngine::add_district>("add_district", &CityEvolutionEngine::add_district);
        ClassDB::bind<&CityEvolutionEngine::edit_district>("edit_district", &CityEvolutionEngine::edit_district);
        ClassDB::bind<&CityEvolutionEngine::plan_lines>("plan_lines", &CityEvolutionEngine::plan_lines);
        ClassDB::bind<&CityEvolutionEngine::advice>("advice", &CityEvolutionEngine::advice);
        ClassDB::bind<&CityEvolutionEngine::launch_rocket>("launch_rocket", &CityEvolutionEngine::launch_rocket);
        ClassDB::bind<&CityEvolutionEngine::port_history>("port_history", &CityEvolutionEngine::port_history);
        ClassDB::bind<&CityEvolutionEngine::port_trade>("port_trade", &CityEvolutionEngine::port_trade);
        ClassDB::bind<&CityEvolutionEngine::workforce>("workforce", &CityEvolutionEngine::workforce);
        ClassDB::bind<&CityEvolutionEngine::park_check>("park_check", &CityEvolutionEngine::park_check);
        ClassDB::bind<&CityEvolutionEngine::build_park>("build_park", &CityEvolutionEngine::build_park);
        ClassDB::bind<&CityEvolutionEngine::survey_info>("survey_info", &CityEvolutionEngine::survey_info);
        ClassDB::bind<&CityEvolutionEngine::buy_survey>("buy_survey", &CityEvolutionEngine::buy_survey);
        ClassDB::bind<&CityEvolutionEngine::deposit_tiles>("deposit_tiles", &CityEvolutionEngine::deposit_tiles);
    }

public:
    bool market_trade(Vector2i tile, int id, bool buying, bool enabled) {
        if(!world || id<0 || id>=STUFF_COUNT) return false;
        auto* m=dynamic_cast<Market*>(at(tile));
        if(!m || m->isDead() || !m->commodityRuleCount[id].maxload) return false;
        if(buying) m->commodityRuleCount[id].take=enabled;
        else m->commodityRuleCount[id].give=enabled;
        return true;
    }
    Array property_sites() {
        Array items;
        if(!world) return items;
        auto& e=world->evolution;
        std::vector<Construction*> homes;
        for(auto* c:world->map.constructions) if(!c->isDead() && GROUP_IS_RESIDENCE(c->constructionGroup->group)) homes.push_back(c);
        std::sort(homes.begin(),homes.end(),[&](auto* a,auto* b){return e.propertyPrice(a->point)>e.propertyPrice(b->point);});
        for(size_t i=0;i<std::min<size_t>(5,homes.size());++i) {
            auto* c=homes[i]; Dictionary d;
            d["tile"]=Vector2i(c->point.x,c->point.y); d["name"]=gd(c->constructionGroup->name); d["price"]=e.propertyPrice(c->point); d["proposal"]=false; items.append(d);
        }
        int n=0;
        for(auto* c:world->map.constructions) {
            if(c->isDead()) continue;
            auto* replacement=e.redevelopmentOption(*world,c->point);
            if(!replacement) continue;
            Dictionary d; d["tile"]=Vector2i(c->point.x,c->point.y); d["name"]=gd(replacement->name);
            d["price"]=replacement->getCosts(*world)+c->constructionGroup->bul_cost; d["proposal"]=true; items.append(d);
            if(++n>=5) break;
        }
        return items;
    }
    bool redevelop(Vector2i tile) {
        if(!world || !world->map.is_inside(point(tile))) return false;
        auto& e=world->evolution;
        auto* replacement=e.redevelopmentOption(*world,point(tile));
        return replacement && e.redevelopFactory(*world,point(tile),*replacement);
    }
    bool register_art(const PackedStringArray& names, const PackedInt32Array& counts) {
        if (names.size() != counts.size()) return false;
        static const bool initialized = [] { initializeModules(); return true; }();
        (void)initialized;
        for (int i = 0; i < names.size(); ++i) {
            const auto name = utf8(names[i]);
            if (name.rfind("Actor/", 0) == 0) extra_art[name] = i;
            const auto it = ResourceGroup::resMap.find(name);
            if (it == ResourceGroup::resMap.end() || !it->second) continue;
            auto* group = it->second;
            group->graphicsInfoVector.resize(std::clamp(counts[i], 0, 1024));
            group->images_loaded = !group->graphicsInfoVector.empty();
            resource_ids[group] = i;
        }
        return true;
    }

    String new_world(int kind, int size, bool village, bool no_trees, int64_t seed, int goal) {
        return new_world_relief(kind,size,village,no_trees,seed,goal,0,false);
    }

    String new_world_relief(int kind, int size, bool village, bool no_trees, int64_t seed, int goal, int relief, bool castle) {
        if (resource_ids.empty()) return "City artwork could not be initialized.";
        if (size != 50 && size != 100 && size != 150 && size != 200 && size != 300 && size != 400)
            return "Unsupported city size.";
        try {
            city_settings settings{village, no_trees};
            const auto world_seed = static_cast<uint32_t>(seed);
            seedWorldGeneration(world_seed);
            settings.natural_relief=kind!=4 && relief>0;
            settings.relief_level=std::clamp(relief,1,3);
            settings.supernatural=kind!=4 && castle;
            settings.terrain_seed=world_seed;
            using Generator = std::unique_ptr<World>(*)(city_settings*, int);
            constexpr std::array<Generator, 5> generators = {
                new_city, new_desert_city, new_temperate_city, new_swamp_city, new_estuary_city
            };
            const auto generator = kind == 6
                ? generators[world_seed % generators.size()]
                : generators[std::clamp(kind == 5 ? 4 : kind, 0, 4)];
            auto city = kind == 4 ? new_barren_city(size) : generator(&settings, size);
            city->evolution.regionalEventSeed = world_seed ? world_seed : 1;
            city->evolution.scenarioGoal = std::clamp(goal, 0, 2);
            city->evolution.scenarioStart = city->total_time;
            world = std::move(city);
            reset_animation();
            return {};
        } catch (const Message::Exception& e) {
            return message_text(e.getMessage());
        } catch (const std::exception& e) {
            return String(e.what());
        }
    }

    String load_city(const String& filename) {
        if (resource_ids.empty()) return "City artwork could not be initialized.";
        try {
            auto loaded = World::load(path_for(filename));
            world = std::move(loaded);
            reset_animation();
            return {};
        } catch (const Message::Exception& e) {
            return message_text(e.getMessage());
        } catch (const std::exception& e) {
            return String(e.what());
        }
    }

    String save_city(const String& filename) const {
        if (!world) return "Open a city first.";
        const auto file = path_for(filename);
        auto pending = file;
        pending += ".tmp";
        try {
            world->save(pending);
            #ifdef _WIN32
            if(!MoveFileExW(pending.c_str(),file.c_str(),MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH))
                throw std::system_error(int(GetLastError()),std::system_category(),"Could not replace save");
#else
            std::filesystem::rename(pending, file);
#endif
            return {};
        } catch (const std::exception& e) {
            std::error_code ignored;
            std::filesystem::remove(pending, ignored);
            return String(e.what());
        }
    }

    Array catalogue() const {
        Array entries;
        if (!world) return entries;
        for (int id = 1; id < NUM_OF_GROUPS; ++id) {
            const auto* group = tool_group(id);
            if (!group) continue;
            Dictionary entry;
            entry["id"] = id;
            entry["name"] = gd(group->getName());
            entry["size"] = group->size;
            entry["range"] = group->range;
            entry["department"] = int(CityEvolution::departmentFor(id));
            entry["count"] = world->stats.groupCount[id];
            PackedStringArray receives, supplies;
            for (Commodity commodity=STUFF_INIT; commodity<STUFF_COUNT; commodity++) {
                const auto& rule=group->commodityRuleCount[commodity];
                if(rule.take) receives.append(gd(commodityName(commodity)));
                if(rule.give) supplies.append(gd(commodityName(commodity)));
            }
            entry["receives"]=receives;
            entry["supplies"]=supplies;
            entry["cost"] = group->getCosts(*world);
            entry["fixed_upkeep"] = facilityUpkeep(group->group)*NUMOF_DAYS_IN_MONTH;
            entry["tech"] = group->tech * 100.0 / MAX_TECH_LEVEL;
            Message::ptr reason;
            entry["unlocked"] = group->can_build(*world, reason);
            entry["reason"] = message_text(std::move(reason));
            const auto resource = ResourceGroup::resMap.find(group->resourceID);
            entry["art"] = resource == ResourceGroup::resMap.end() ? -1 : resource_id(resource->second);
            entries.append(entry);
        }
        return entries;
    }

    // Same coverage math as the desktop map: generic range, transit walk area,
    // and the working/design substation radius. Return bounded tile coordinates.
    PackedInt32Array coverage(int id, Vector2i tile, bool existing) const {
        PackedInt32Array out;
        if(!world || !world->map.is_visible(point(tile))) return out;
        const auto* group=tool_group(id);
        const auto* selected=existing ? at(tile) : nullptr;
        if(existing && selected) { group=selected->constructionGroup; tile={selected->point.x,selected->point.y}; }
        if(!group || group->group==GROUP_CITY_PARK || group->group==GROUP_PARKLAND) return out;
        const int mode=TransitSystem::stationMode(group->group);
        int reach=group->range, size=group->size;
        if(mode>=0) reach=mode==TransitSystem::BUS?TransitSystem::busReach(size):TransitSystem::walkingRadius(mode);
        if(group->group==GROUP_SUBSTATION) { reach=selected?substationReach(*selected):MaxSubstationReach; size=1; }
        if(reach<=0 && group->group!=GROUP_SUBSTATION) return out;
        auto append=[&](int x,int y,int style) {
            if(world->map.is_visible({x,y})) { out.append(x); out.append(y); out.append(style); }
        };
        for(int y=-reach;y<size+reach;++y) for(int x=-reach;x<size+reach;++x) {
            if(mode>=0 && x!=-reach && y!=-reach && x!=size+reach-1 && y!=size+reach-1) continue;
            append(tile.x+x,tile.y+y,mode>=0?1:group->group==GROUP_SUBSTATION?3:0);
        }
        if(mode>=0) for(const auto& [key,steps]:TransitSystem::walkingArea(*world,point(tile),group->size,mode))
            append(key%world->map.len(),key/world->map.len(),steps==0?4:2);
        return out;
    }

    Dictionary terrain_brush(int id, Vector2i tile, int size, bool apply) {
        Dictionary out;
        int cost=0;
        std::string error="Choose a terrain tool.";
        if(world && id>=-12 && id<=-10) {
            error=Terrain::brush(*world,point(tile),id==-10?Terrain::Edit::Raise:id==-11?Terrain::Edit::Lower:Terrain::Edit::Flatten,size,apply,cost);
            if(apply && error.empty()) river_refresh_at=0;
        }
        out["error"]=gd(error);
        out["cost"]=cost;
        return out;
    }

    Dictionary freight_report() const {
        Dictionary out;
        if(!world) return out;
        const auto& f=world->freightDiagnostics;
        out["day"]=f.day;
        out["warehouses"]=f.warehouses;
        out["connected"]=f.connected;
        out["goods_ready"]=CityEvolution::goodsReadiness(*world);
        out["labor_ready"]=CityEvolution::laborReadiness(*world);
        Array rows;
        for(auto c:freightCommodities) {
            Dictionary row;
            row["name"]=gd(commodityName(c));
            row["cart"]=f.byCart[c];
            row["route"]=f.byRoute[c];
            row["used"]=f.routeUsed[c];
            row["capacity"]=f.routeCapacity[c];
            row["saturated"]=f.saturatedTiles[c];
            rows.append(row);
        }
        out["rows"]=rows;
        return out;
    }

    String build_check(int id, Vector2i tile) const {
        if (!world || !world->map.is_visible(point(tile))) return "Outside the buildable area.";
        if (id >= -12 && id <= -10) {
            if (!world->map.reliefEnabled) return "Terraforming requires natural relief.";
            const int radius=id==-12?1:0;
            for(int y=-radius;y<=radius;++y) for(int x=-radius;x<=radius;++x) {
                const auto q=point(tile).e(x).s(y);
                if(!world->map.is_visible(q)||!world->map(q)->is_bare()) return "Clear land only.";
            }
            return {};
        }
        const auto* group = tool_group(id);
        if (!group) return "Choose a building.";
        Message::ptr reason;
        if (!group->can_build(*world, reason) || !group->can_build_here(*world, point(tile), reason))
            return reason ? message_text(reason) : String("This building cannot be placed here.");
        return {};
    }

    String edit_tile(int id, Vector2i tile, int layer) {
        if (!world || !world->map.is_visible(point(tile))) return "Outside the buildable area.";
        const auto p = point(tile);
        river_refresh_at=0;
        try {
            if (id >= -12 && id <= -10) {
                const auto result=Terrain::edit(*world,p,id==-10?Terrain::Edit::Raise:id==-11?Terrain::Edit::Lower:Terrain::Edit::Flatten);
                return result.rfind("Terrain changed.",0)==0?String():gd(result);
            }
            if (id == -1) {
                if(layer==4) return world->transit.removeCable(*world,p)?String():String("There is no cable line here.");
                if ((layer == 2 || layer == 3) && world->transit.remove(*world, p, layer == 3)) return {};
                if (layer == 2 || layer == 3) return "There is no track on this layer.";
                world->bulldozeArea(p);
            } else if (id == -2) {
                world->floodArea(p);
            } else if (id == -3) {
                world->evacuateArea(p);
            } else if (auto* group = tool_group(id)) {
                if(id==GROUP_CABLE_TRACK) {
                    if(!world->transit.placeCable(*world,p)) return "Cable line cannot be placed here.";
                } else if (id == GROUP_METRO_TRACK || id == GROUP_ELEVATED_TRACK) {
                    if (!world->transit.place(*world, p, id == GROUP_ELEVATED_TRACK))
                        return "Track cannot be placed here.";
                } else {
                    world->buildConstruction(*group, p);
                }
            } else {
                return "Choose a building.";
            }
        } catch (const Message::Exception& e) {
            return message_text(e.getMessage());
        } catch (const std::exception& e) {
            return String(e.what());
        }
        return {};
    }

    String advance(int days, int milliseconds) {
        if (!world) return {};
        try {
            for (int i = 0; i < std::clamp(days, 0, 32) && !world->gameEnd; ++i) world->do_time_step();
            const int elapsed = std::clamp(milliseconds, 0, 250);
            const auto now=std::time(nullptr);
            if(const auto* local=std::localtime(&now))
                world->evolution.setHolidaySnow(CityEvolution::holiday(local->tm_mon+1,local->tm_mday));
            // As in Preview 40, elapsed play time drives the visual seasons.
            // Keep the separate pedestrian and construction animation clock.
            world->evolution.advance(season_running ? milliseconds : 0);
            animation_ms += elapsed;
            world->do_animate(animation_ms);
            advance_streets(elapsed);
        } catch (const Message::Exception& e) {
            return message_text(e.getMessage());
        } catch (const std::exception& e) {
            return String(e.what());
        }
        return {};
    }

    Array take_messages() {
        Array result;
        if (!world) return result;
        auto add = [&](const std::string& title, const std::string& body,
                       const std::string& icon, Vector2i location = {-1,-1},
                       bool launch = false) {
            Dictionary d;
            d["title"] = gd(title);
            d["text"] = gd(body);
            d["icon"] = gd(icon);
            d["location"] = location;
            d["launch"] = launch;
            result.append(d);
        };
        auto& civic = world->civic;
        if (civic.corruptionNoticePending && civic.policeAvailable(*world)) {
            civic.corruptionNoticePending = false;
            if (civic.missingFunds > 0)
                add("Corruption scandal", "$" + std::to_string(civic.missingFunds)
                    + " in public funds are missing. Restore police funding to at least 60%, supply nearby stations and establish courts to support investigations.", "warning");
        }
        if (civic.zombieNoticePending) {
            civic.zombieNoticePending = false;
            add("Pollution outbreak", "Your city was so polluted that zombies appeared. S.T.A.R.S. report for duty! Police crews are responding; reduce pollution to prevent another outbreak.", "warning");
        }
        for (int i = 0; i < 32; ++i) {
            auto message = world->popMessage();
            if (!message) break;
            if (auto m = dynamic_message_cast<CityRequirementMessage>(message))
                add("City requirements", m->text, "info");
            else if (auto m = dynamic_message_cast<FireStartedMessage>(message))
                add("Fire!", "A fire was reported at a " + m->getGroup().name
                    + ". A funded, staffed fire station can send a crew if it has a route.", "warning", {m->getPoint().x,m->getPoint().y});
            else if (auto m = dynamic_message_cast<OutOfMoneyMessage>(message)) {
                if (m->isOutOfCredit())
                    add("Warning!", "Out of credit. Further purchases may be blocked until the city recovers.", "warning");
                // Ordinary debt crossings remain City Times entries (Hotfix 2).
            } else if (auto m = dynamic_message_cast<RocketReadyMessage>(message))
                add("Rocket Ready", "A rocket has finished construction and is ready for takeoff. Launch now or later?", "info", {m->getPoint().x,m->getPoint().y}, true);
            else if (auto m = dynamic_message_cast<RocketResultMessage>(message))
                add(m->getResult()==RocketResultMessage::LaunchResult::EVAC_WIN ? "You Won!" : "Rocket Launched",
                    m->str(), m->getResult()==RocketResultMessage::LaunchResult::FAIL ? "warning" : "info");
            else if (dynamic_message_cast<NoPeopleLeftMessage>(message))
                add("You Lost!", "Everyone died. Your city has fallen into ruin.", "warning");
            else if (dynamic_message_cast<SustainableEconomyMessage>(message))
                add("You Won!", "The city council has determined the economy is sustainable and may continue indefinitely in prosperity.", "info");
            else if (!dynamic_message_cast<OutsideMapMessage>(message))
                add("City notice", message->str(), "info");
        }
        return result;
    }

    Dictionary snapshot() const {
        Dictionary d;
        if (!world) return d;
        const auto& e = world->evolution;
        const auto& t = world->transit;
        const auto& c = world->civic;
        d["coal_known"]=bool(world->coal_survey_done);
        d["size"] = world->map.len();
        d["focus"] = Vector2i(world->map.recentPoint.x, world->map.recentPoint.y);
        d["day"] = world->total_time;
        d["money"] = world->total_money;
        d["population"] = world->stats.population.population_m.stat / NUMOF_DAYS_IN_MONTH;
        d["unhoused"] = world->people_pool;
        d["starving_history"] = world->stats.history.starve.empty() ? 0 : world->stats.history.starve.front();
        d["unemployed_history"] = world->stats.history.nojobs.empty() ? 0 : world->stats.history.nojobs.front();
        d["pedestrians"] = e.pedestrians;
        d["traffic"] = street_traffic;
        d["tech"] = 100.0 * world->tech_level / MAX_TECH_LEVEL;
        d["buildings"] = static_cast<int>(world->map.constructions.size());
        d["darkness"] = e.darkness();
        d["snow"] = e.snowCover;
        d["weather"] = e.currentWeather();
        d["time"] = e.visualTime;
        d["flash"] = e.lightningFlash();
        d["sky_mode"] = e.skyMode;
        d["weather_mode"] = e.weatherMode;
        d["city_name"] = gd(e.cityName);
        d["approval"] = e.approval;
        d["mayor"] = e.mayorMode != 0;
        d["autonomy"] = e.fullAutonomy;
        d["mayor_report"] = gd(e.mayorReport);
        d["mayor_scope"] = gd(e.mayorScopeText());
        d["mayor_budget"] = e.mayorBudget;
        d["mayor_spent"] = e.mayorSpent;
        d["district_outlines"] = e.districtOutlines;
        d["mayor_zone_start"] = e.mayorScope == 2 ? Vector2i(e.mayorX0,e.mayorY0) : Vector2i(-1,-1);
        d["mayor_zone_end"] = e.mayorScope == 2 ? Vector2i(e.mayorX1,e.mayorY1) : Vector2i(-1,-1);
        d["mayor_district"] = e.mayorScope == 1 ? e.mayorDistrict : -1;
        d["mayor_pace"] = e.mayorPace;
        d["mayor_roads"] = e.mayorRoads;
        d["mayor_services"] = e.mayorServices;
        d["mayor_parks"] = e.mayorParks;
        d["plan_state"] = e.planState;
        d["plan_auto"] = e.planAuto != 0;
        d["elections"] = e.electionCount;
        d["last_vote"] = e.lastVote;
        d["next_election"] = e.nextElection;
        d["tax"] = world->money_rates.income_tax;
        d["goods_tax"] = world->money_rates.goods_tax;
        d["social"] = world->money_rates.dole;
        d["tax_ceiling"] = c.taxCeiling;
        d["reserve"] = c.reserve;
        d["tax_advice"] = gd(c.financialAdvice(*world));
        d["funding_note"] = gd(c.fundingNote);
        d["flu"] = world->flu.enabled;
        d["flu_cases"] = world->flu.active;
        d["crews"] = int(c.units.size());
        d["bank_rate"] = c.bankRate;
        d["bank_default"] = c.defaultRate;
        d["bank_net"] = c.lastBankNet;
        d["banks"] = int(world->stats.groupCount[GROUP_BANK]);
        d["crime_reports"] = c.crimeReports;
        d["thefts_solved"] = c.theftsSolved;
        d["justice"] = c.justiceCoverage;
        d["missing_funds"] = c.missingFunds;
        d["police_available"] = c.policeAvailable(*world);
        d["recovered_funds"] = -1LL * world->stats.income.recovered_funds.acc;
        d["tax_referendum"] = e.taxReferendum;
        d["quick_seasons"] = e.quickSeasons;
        d["season_choice"] = e.quickSeasons ? 4 : e.seasonChoice;
        d["display_season"] = e.displaySeason();
        d["season_clock"] = e.seasonClock;
        d["powered_homes"] = e.poweredHomes;
        d["homes"] = e.homes;
        d["businesses"] = e.operatingBusinesses;
        d["jobs"] = e.newJobs;
        d["amenities"] = e.amenities;
        d["spiritual"] = e.spiritualCoverage;
        d["churches"] = e.churchesWorking;
        d["solar"] = e.solarPercent();
        d["visitor_demand"] = e.visitorDemand;
        d["regional_event"] = regionalEvent(*world, world->total_time);
        d["grid_trade"] = gridTradePrice(*world);
        d["plan_focus"] = gd(CityEvolution::focusName(e.planFocus));
        d["plan_budget"] = e.planBudgetYear;
        d["airport_fare"] = e.airportFare;
        d["airport_tickets"] = e.ticketsPerDay();
        int airports=0, operating=0;
        for (const auto* b:world->map.constructions)
            if (!b->isDead() && b->constructionGroup->group==GROUP_AIRPORT) {
                ++airports; operating+=static_cast<const CityBusiness*>(b)->operating;
            }
        d["airports"] = airports;
        d["airports_operating"] = operating;
        d["served_homes"] = int(t.servedHomes.size());
        d["shopping_trips"] = std::accumulate(t.shoppingTrips.begin(),t.shoppingTrips.end(),0);
        d["fare_revenue"] = t.faresMonth;
        const auto upkeep = [&](int group) {
            return int(world->stats.groupCount[group])*facilityUpkeep(group)*NUMOF_DAYS_IN_MONTH;
        };
        d["stop_upkeep"] = upkeep(GROUP_BUS_STOP);
        d["terminal_upkeep"] = upkeep(GROUP_BUS_TERMINAL);
        d["station_upkeep"] = upkeep(GROUP_RAIL_STATION)+upkeep(GROUP_METRO_STATION)+upkeep(GROUP_ELEVATED_STATION)+upkeep(GROUP_CABLE_STATION);
        d["relief_enabled"]=world->map.reliefEnabled;
        d["castle"]=Vector2i(world->map.castle.x,world->map.castle.y);
        d["castle_visit"]=Vector2i(world->map.castleVisit.x,world->map.castleVisit.y);
        d["freight_upkeep"] = upkeep(GROUP_WAREHOUSE)+upkeep(GROUP_LARGE_WAREHOUSE)+upkeep(GROUP_DELIVERY_HUB);
        d["road_upkeep"] = int(world->stats.groupCount[GROUP_ROAD]+world->stats.groupCount[GROUP_ROAD_BRIDGE])*world->money_rates.transport_cost;
        d["rail_upkeep"] = 3*int(world->stats.groupCount[GROUP_RAIL]+world->stats.groupCount[GROUP_RAIL_BRIDGE])*world->money_rates.transport_cost;
        d["capital_ytd"] = world->stats.expenses.construction.acc;
        PackedInt32Array unstaffed, facilities;
        for (int i=0;i<TransitSystem::MODE_COUNT;++i) unstaffed.append(t.unstaffed[i]);
        facilities.append(world->stats.groupCount[GROUP_SCHOOL]+world->stats.groupCount[GROUP_UNIVERSITY]);
        facilities.append(world->stats.groupCount[GROUP_HEALTH]);
        facilities.append(world->stats.groupCount[GROUP_FIRESTATION]);
        facilities.append(world->stats.groupCount[GROUP_POLICE]);
        d["unstaffed"]=unstaffed;
        d["facilities"]=facilities;
        d["auto_tax"] = c.autoTax;
        d["auto_budget"] = c.autoBudget;
        d["crime"] = c.crime;
        d["sick"] = c.sickTotal;
        d["education"] = c.education;
        d["tax_limit"] = e.incomeTaxLimit;
        d["ended"] = world->gameEnd;
        d["goal"] = e.scenarioGoal;
        d["achievements"]=e.achievementFlags;
        const auto ledger=c.monthlyFiscal(*world);
        d["monthly_receipts"]=ledger.revenue;
        d["operating_cost"]=ledger.operating;
        d["harvest"]=CityEvolution::harvestPercent(world->total_time);
        d["season"]=gd(CityEvolution::seasonName(CityEvolution::seasonAt(world->total_time)));
        d["holiday"]=e.holidaySnow;
        d["goal_status"] = gd(regionalGoals(*world));
        PackedInt32Array funding, passengers, connected, disconnected, fares;
        for (int i = 0; i < TransitSystem::MODE_COUNT; ++i) {
            if(i<4) funding.append(c.budget[i]);
            passengers.append(t.passengers[i]);
            connected.append(t.connected[i]);
            disconnected.append(t.disconnected[i]);
            fares.append(t.fares[i]);
        }
        d["funding"] = funding;
        d["passengers"] = passengers;
        d["connected"] = connected;
        d["disconnected"] = disconnected;
        d["fares"] = fares;
        PackedStringArray headlines;
        for (const auto& line : e.news) headlines.append(gd(line));
        d["headlines"] = headlines;
        return d;
    }

    Dictionary inspect_tile(Vector2i tile) const {
        Dictionary d;
        if (!world || !world->map.is_inside(point(tile))) return d;
        const auto& map_tile = *world->map(point(tile));
        const auto* c = at(tile);
        auto* group = c ? c->constructionGroup : map_tile.getTileConstructionGroup();
        d["name"] = gd(group->getName());
        d["id"] = group->group;
        const auto* sound_resource = c ? c->soundGroup : map_tile.getTileResourceGroup();
        d["sound_resource"] = sound_resource ? gd(sound_resource->resourceID) : String();
        d["base_resource"] = gd(group->resourceID);
        d["anchor"] = c ? Vector2i(c->point.x, c->point.y) : tile;
        d["size"] = group->size;
        d["pollution"] = map_tile.pollution;
        d["altitude"] = map_tile.ground.altitude;
        d["relief"] = map_tile.relief;
        const int district=world->evolution.districtAt(tile.x,tile.y);
        if(district>=0 && district<int(world->evolution.districts.size()))d["district"]=gd(world->evolution.districts[district].name);
        if(c) d["supply_block"] = gd(CityEvolution::supplyBlock(*c));
        d["transit"] = world->transit.covered(point(tile), world->map.len());
        const auto* home = dynamic_cast<const Residence*>(c);
        if (home) {
            d["residents"] = home->local_population;
            d["capacity"] = home->max_population;
            d["powered"] = home->hasElectricity();
            d["power_stock"] = home->commodityCount[STUFF_LOVOLT];
            d["power_needed"] = home->powerNeeded();
        }
        Array stock;
        if (c) for (int k = STUFF_INIT; k < STUFF_COUNT; ++k) {
            const int capacity = group->commodityRuleCount[k].maxload;
            if (capacity <= 0) continue;
            Dictionary item;
            item["id"] = k;
            item["name"] = gd(Construction::getStuffName(static_cast<Commodity>(k)));
            item["amount"] = c->commodityCount[k];
            item["capacity"] = capacity;
            item["daily_need"] = CityEvolution::dailyNeed(*c,k);
            if (const auto* market=dynamic_cast<const Market*>(c)) {
                item["buy"]=market->commodityRuleCount[k].take;
                item["sell"]=market->commodityRuleCount[k].give;
            }
            if (const auto* port = dynamic_cast<const Port*>(c); port && port_product(k)) {
                const auto& rule = port->commodityRuleCount[k];
                item["trade"] = rule.take == rule.give ? 0 : rule.take ? 1 : 2;
                item["can_import"] = world->tradeRule[k].take;
                item["can_export"] = world->tradeRule[k].give;
                if (k == STUFF_HIVOLT) item["name"] = "Grid power";
            }
            stock.append(item);
        }
        if (const auto* port = dynamic_cast<const Port*>(c)) {
            d["port_active_days"] = port->busy;
            d["port_labor"] = port->commodityCount[STUFF_LABOR];
            d["port_labor_needed"] = PORT_LABOR;
            d["port_imports"] = port->lastm_ic;
            d["port_exports"] = port->lastm_et / 100.0;
            d["port_imports_mtd"] = port->monthly_ic;
            d["port_exports_mtd"] = port->monthly_et / 100.0;
        }
        if (const auto* industry = dynamic_cast<const RiverIndustry*>(c))
            d["status"] = gd(industry->status());
        const auto* monument = dynamic_cast<const Monument*>(c);
        if (monument) {
            d["completion"] = monument->completion;
            d["labor_used"] = monument->labor_consumed;
            d["labor_goal"] = BUILD_MONUMENT_LABOR;
            d["building_now"] = monument->building_now && monument->completion < 100;
        }
        if (const auto* rocket = dynamic_cast<const RocketPad*>(c))
            d["rocket_ready"] = rocket->stage == RocketPad::AWAITING;
        d["property"]=world->evolution.propertyPrice(point(tile));
        if(c) {
            Mps inv,prod;
            c->report(inv,false);
            c->report(prod,true);
            PackedStringArray a,b,notes;
            for(const auto& line:inv.lines) a.append(gd(line));
            for(const auto& line:prod.lines) b.append(gd(line));
            d["inventory_lines"]=a;
            d["production_lines"]=b;
            if(home) {
                // Power status is independent of occupancy, including newly built homes.
                if(!home->hasElectricity()) notes.append("No electricity delivered");
                if(home->local_population>0) {
                    if(!(home->flags&FLAG_FED)) notes.append("Food shortage");
                    if(!(home->flags&FLAG_EMPLOYED)) notes.append("Residents need jobs");
                }
            }
            for(int k=STUFF_INIT;k<STUFF_COUNT && notes.size()<3;k++) {
                int need=(c->commodityMaxCons[k]+99)/100, out=(c->commodityMaxProd[k]+99)/100;
                int cap=group->commodityRuleCount[k].maxload;
                auto name=Construction::getStuffName(static_cast<Commodity>(k));
                if(monument && k==STUFF_LABOR) {
                    if(monument->completion<100 && c->commodityCount[k]<=MONUMENT_GET_LABOR && !monument->building_now)
                        notes.append("Waiting for labor");
                    continue;
                }
                if(need>0&&c->commodityCount[k]<need) notes.append(gd(std::string("Needs ")+name));
                else if(out>0&&cap>0&&c->commodityCount[k]>cap-out) notes.append(gd(std::string(name)+" output backed up"));
            }
            d["notes"]=notes;
        }
        d["stock"] = stock;
        return d;
    }

    // Each render record stores foot X/Y, resource index, frame, pixel offsets,
    // lighting flags and render kind. Terrain precedes depth-sorted objects.
    PackedInt32Array boat_tiles(Rect2i region) {
        PackedInt32Array result;
        if(!world) return result;
        auto actor=[&](const std::string& asset,MapPoint a,MapPoint b,float fraction,int height,int flags,int,int lane,int kind){
            const auto it=extra_art.find(asset);
            if(it==extra_art.end() || !region.has_point({a.x,a.y})) return;
            const int dx=b.x-a.x,dy=b.y-a.y;
            const int direction=dx>0?0:dy>0?1:dx<0?2:3;
            for(int value:{a.x,a.y,it->second,direction,
                int(std::lround(fraction*(dx-dy)*64))+lane,
                int(std::lround(fraction*(dx+dy)*32))-height,flags,kind}) result.append(value);
        };
        refresh_river_routes();
        for (const auto& boat : river_boats) {
            if (boat.group) {
                const auto* dock = world->map(boat.dock)->construction;
                if (!dock || dock->isDead() || dock->constructionGroup->group != boat.group) continue;
            }
            const int segments=int(boat.path.size())-1;
            const int clock=int((animation_ms+boat.offset)%3600000UL);
            const auto pose=MarineVisual::pose(clock,segments,boat.tile_ms,boat.dock_ms,boat.far_ms);
            const auto first=boat.path[pose.outbound?pose.segment:segments-pose.segment];
            const auto second=boat.path[pose.outbound?pose.segment+1:segments-pose.segment-1];
            if(!(boat.ocean && pose.offshore) && openBoatWater(*world,first) && openBoatWater(*world,second)) {
                const int fishing=boat.fishing && !pose.moving && (pose.offshore || !boat.group)?2048:0;
                actor(boat.asset,first,second,pose.blend,0,boat.width|(!pose.moving?256:0)|fishing,-1,0,8);
            }
            if(boat.fishing && !boat.group) {
                const float cycle=std::fmod(clock/11000.f,2.f);
                const float index=(cycle<=1.f?cycle:2.f-cycle)*segments;
                const int segment=std::min(segments-1,int(index));
                const auto a=boat.path[segment], b=boat.path[segment+1];
                if(openBoatWater(*world,a)&&openBoatWater(*world,b))
                    for(int i=0;i<2;++i)actor("Actor/coastal-bird",cycle<=1.f?a:b,cycle<=1.f?b:a,
                        cycle<=1.f?index-segment:1.f-index+segment,0,i,-1,i*18-9,9);
            }
        }
        return result;
    }

    // Elevation is deliberately separate from the historical hydrology altitude.
    static constexpr float relief_scale=420.0f;
    // 3D presentation only: forest and open terrain share grid corners.
    // The 2D terrain rules, stored integer levels and graded infrastructure
    // remain untouched. Water, roads and occupied sites retain native surfaces.
    static bool natural_visual_ground(const Map& map, MapPoint p) {
        return map.is_visible(p) && map(p)->is_bare() && GROUP_IS_BARE(map(p)->getGroup());
    }
    static std::array<float,4> visual_surface_levels(const Map& map, MapPoint p) {
        if(!natural_visual_ground(map,p)) return Terrain::surfaceLevels(map,p);
        std::array<float,4> levels{};
        const MapPoint corners[]={p,p.e(),p.e().s(),p.s()};
        for(int i=0;i<4;++i) {
            const auto c=corners[i];
            float sum=0; int count=0;
            for(auto q:{c,c.w(),c.nw(),c.n()}) {
                if(!natural_visual_ground(map,q)) continue;
                sum+=map(q)->relief; ++count;
            }
            levels[i]=count?sum/count:map(p)->relief;
        }
        return levels;
    }
    int terrain_height_mm(Vector2i mm) const {
        if(!world||!world->map.reliefEnabled) return 0;
        const MapPoint p(int(std::floor(mm.x/1000.0+0.5)),int(std::floor(mm.y/1000.0+0.5)));
        if(!world->map.is_inside(p)) return 0;
        const auto h=visual_surface_levels(world->map,p);
        float u=(mm.x-p.x*1000+500)/1000.f,v=(mm.y-p.y*1000+500)/1000.f;
        return int(relief_scale*(u>=v?(1-u)*h[0]+(u-v)*h[1]+v*h[2]:(1-v)*h[0]+u*h[2]+(v-u)*h[3]));
    }
    PackedInt32Array relief_cells(Rect2i region) const {
        PackedInt32Array out;
        if(!world) return out;
        const int n=world->map.len();
        const auto area=region.intersection({0,0,n,n});
        out.reserve(area.size.x*area.size.y*7);
        // Cache the raw centres and natural-ground classification once for
        // this snapshot, rather than repeating map lookups at every corner.
        const auto halo=Rect2i(area.position.x-1,area.position.y-1,area.size.x+2,area.size.y+2).intersection({0,0,n,n});
        struct Sample {int level=0;bool natural=false;};
        std::vector<Sample> samples(halo.size.x*halo.size.y);
        const auto index=[&](int x,int y){return (y-halo.position.y)*halo.size.x+x-halo.position.x;};
        if(world->map.reliefEnabled)for(int y=halo.position.y;y<halo.get_end().y;++y)
        for(int x=halo.position.x;x<halo.get_end().x;++x) {
            const MapPoint p(x,y);
            samples[index(x,y)]={world->map(p)->relief,natural_visual_ground(world->map,p)};
        }
        for(int y=area.position.y;y<area.get_end().y;++y)
        for(int x=area.position.x;x<area.get_end().x;++x) {
            const MapPoint p(x,y);
            std::array<float,4> h{};
            const bool natural=world->map.reliefEnabled&&samples[index(x,y)].natural;
            if(natural) {
                const int cx[]={0,1,1,0},cy[]={0,0,1,1};
                for(int i=0;i<4;++i) {
                    float sum=0;int count=0;
                    for(int j=0;j<4;++j) {
                        const int xx=x+cx[i]+j%2-1,yy=y+cy[i]+j/2-1;
                        if(!halo.has_point({xx,yy}))continue;
                        const auto q=samples[index(xx,yy)];
                        if(q.natural){sum+=q.level;++count;}
                    }
                    h[i]=count?sum/count:samples[index(x,y)].level;
                }
            }else if(world->map.reliefEnabled)h=Terrain::surfaceLevels(world->map,p);
            int falls=0,cable=0,bit=1;
            if(world->transit.cables.count(y*n+x)) cable=16;
            for(auto q:{p.e(),p.s(),p.w(),p.n()}) {
                if(world->map.is_inside(q)) {
                    if(world->map.reliefEnabled&&Terrain::waterfall(world->map,p,q)) falls|=bit;
                    auto* c=world->map(q)->reportingConstruction;
                    if(cable&&world->transit.cables.count(q.y*n+q.x)) cable|=bit;
                    if(cable&&c&&c->constructionGroup->group==GROUP_CABLE_STATION) cable|=bit|(bit<<5);
                }
                bit<<=1;
            }
            if(world->map.reliefEnabled&&Terrain::cascadeBank(world->map,p)) falls|=16;
            if(natural) falls|=32;
            out.insert(out.end(),{int(world->map(p)->relief*relief_scale),int(h[0]*relief_scale),int(h[1]*relief_scale),int(h[2]*relief_scale),int(h[3]*relief_scale),falls,cable});
        }
        return out;
    }
    // CPU-only packed mesh buffers. Keep mesh creation/upload in Godot on
    // the main thread; the heavy per-tile geometry work is native.
    Dictionary relief_mesh(Rect2i region) const {
        Dictionary result;
        PackedVector3Array verts,normals,fallVerts;
        PackedVector2Array uv,uv2,fallUV;
        PackedInt32Array indices;
        if(!world || !world->map.reliefEnabled) return result;
        const int n=world->map.len();
        const auto area=region.intersection({0,0,n,n});
        const auto halo=Rect2i(area.position.x-1,area.position.y-1,area.size.x+2,area.size.y+2).intersection({0,0,n,n});
        const auto heights=relief_cells(halo);
        const auto off=[&](int x,int y){return ((y-halo.position.y)*halo.size.x+x-halo.position.x)*7;};
        const auto cell=[&](int x,int y,int k){return heights[off(x,y)+k]*.001f;};
        const auto sub=[](Float3 a,Float3 b){return Float3{a.x-b.x,a.y-b.y,a.z-b.z};};
        const auto norm=[](Float3 v){
            const float len=std::sqrt(v.x*v.x+v.y*v.y+v.z*v.z);
            return len>1e-7f?Float3{v.x/len,v.y/len,v.z/len}:Float3{0,1,0};
        };
        const auto cross=[](Float3 a,Float3 b){return Float3{a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x};};
        const auto smooth_normal=[&](int x,int y){
            float h[4]={}; int valid=0,count=0; float sum=0;
            for(int j=0;j<4;++j) {
                const int xx=x+j%2-1, yy=y+j/2-1;
                if(!halo.has_point({xx,yy}) || !(heights[off(xx,yy)+5]&32))continue;
                h[j]=cell(xx,yy,0);sum+=h[j];valid|=1<<j;++count;
            }
            if(!count)return Float3{0,1,0};
            for(int j=0;j<4;++j)if(!(valid&(1<<j)))h[j]=sum/count;
            return norm({(h[0]+h[2]-h[1]-h[3])*.5f,1,(h[0]+h[1]-h[2]-h[3])*.5f});
        };
        const auto vertex=[&](Float3 p,Float3 normal,unsigned pigment,float tag){
            verts.append(p);normals.append(normal);
            uv.append({float((pigment>>16)&255)/255.f,float((pigment>>8)&255)/255.f});
            uv2.append({float(pigment&255)/255.f,tag});
        };
        const auto triangle=[&](Float3 a,Float3 b,Float3 c,unsigned pigment,float tag){
            const auto v=cross(sub(c,a),sub(b,a));
            if(v.x*v.x+v.y*v.y+v.z*v.z<1e-12f)return;
            const auto normal=norm(v);
            const int base=int(verts.size());
            vertex(a,normal,pigment,tag);vertex(b,normal,pigment,tag);vertex(c,normal,pigment,tag);
            indices.insert(indices.end(),{base,base+1,base+2});
        };
        const int dx[]={0,1,0,-1},dz[]={-1,0,1,0};
        const int cx[]={0,1,1,0},cz[]={0,0,1,1};
        const unsigned greens[]={0x88ac59,0x87a957,0x84a854,0x91b15e};
        verts.reserve(area.size.x*area.size.y*4);
        normals.reserve(verts.capacity());uv.reserve(verts.capacity());uv2.reserve(verts.capacity());
        indices.reserve(area.size.x*area.size.y*6);
        for(int z=area.position.y;z<area.get_end().y;++z)
        for(int x=area.position.x;x<area.get_end().x;++x) {
            const auto* t=world->map(MapPoint(x,z));
            const int flags=heights[off(x,z)+5];
            Float3 q[4];
            for(int i=0;i<4;++i)q[i]={x+cx[i]-.5f,cell(x,z,i+1),z+cz[i]-.5f};
            const bool rock=flags&16, natural=flags&32;
            unsigned seed=unsigned(x)*73856093u^unsigned(z)*19349663u;
            seed^=seed>>16;seed*=0x7feb352du;seed^=seed>>15;
            const unsigned color=t->group==GROUP_DESERT?0xb0aa91:rock?0x9f8a62:greens[seed&3];
            const float tag=t->group==GROUP_DESERT?.205f:rock?.27f:.93f;
            if(!t->is_water()) {
                if(natural) {
                    const int base=int(verts.size());
                    for(int i=0;i<4;++i)vertex(q[i],smooth_normal(x+cx[i],z+cz[i]),color,tag);
                    indices.insert(indices.end(),{base,base+1,base+2,base,base+2,base+3});
                }else{
                    triangle(q[0],q[1],q[2],color,tag);triangle(q[0],q[2],q[3],color,tag);
                }
            }
            for(int edge=0;edge<4;++edge) {
                const int xx=x+dx[edge],zz=z+dz[edge];
                auto a=q[edge],b=q[(edge+1)%4];
                const float la=halo.has_point({xx,zz})?cell(xx,zz,1+(edge+3)%4):-.16f;
                const float lb=halo.has_point({xx,zz})?cell(xx,zz,1+(edge+2)%4):-.16f;
                if(a.y>la+.0001f||b.y>lb+.0001f) {
                    const Float3 aa{a.x,std::min(a.y,la),a.z},bb{b.x,std::min(b.y,lb),b.z};
                    const unsigned wall=rock?0x8a806e:0x846f58;
                    triangle(b,a,aa,wall,1);triangle(b,aa,bb,wall,1);
                }
                if(flags&(1<<((edge+3)%4))) {
                    a.x+=dx[edge]*.012f;a.z+=dz[edge]*.012f;
                    b.x+=dx[edge]*.012f;b.z+=dz[edge]*.012f;
                    const Float3 points[]={a,b,{b.x,lb,b.z},{a.x,la,a.z}};
                    const Float2 tex[]={{0,0},{1,0},{1,1},{0,1}};
                    for(int i:{0,1,2,0,2,3}){fallVerts.append(points[i]);fallUV.append(tex[i]);}
                }
            }
        }
        result["vertices"]=verts;result["normals"]=normals;result["uv"]=uv;result["uv2"]=uv2;
        result["indices"]=indices;result["fall_vertices"]=fallVerts;result["fall_uv"]=fallUV;
        return result;
    }
    void grade_routes(Rect2i r) {
        if(world&&world->map.reliefEnabled) Terrain::gradeBridgeApproaches(world->map,r.position.x,r.position.y,r.get_end().x-1,r.get_end().y-1);
    }
    int bridge_height_mm(Vector2i mm) const {
        if(!world)return 0;
        const MapPoint p(int(std::lround(mm.x/1000.0)),int(std::lround(mm.y/1000.0)));
        if(!world->map.is_inside(p)||!world->map(p)->is_transport())return 0;
        if(world->map(p)->is_water())return 280;
        const int mask=bridge_approaches(p), x=mm.x-p.x*1000, y=mm.y-p.y*1000;
        int height=0, bit=1;
        for(int v:{x,y,-x,-y}) {
            if(mask&bit)height=std::max(height,std::clamp((v+500)*280/1000,0,280));
            bit<<=1;
        }
        return height;
    }

    Dictionary city_news() const {
        Dictionary result;
        Array months, incidents;
        if(world) {
            const auto& headlines=world->evolution.news;
            for(const auto& line:headlines) {
                const auto entry=CityNews::monthly(line);
                if(entry.date.empty())continue;
                Dictionary d;d["date"]=gd(entry.date);d["summary"]=gd(entry.summary);d["treasury"]=gd(entry.treasury);
                months.append(d);
            }
            for(const auto& event:CityNews::events(headlines)) {
                Dictionary d;d["period"]=gd(event.period);d["text"]=gd(event.text);incidents.append(d);
            }
        }
        result["months"]=months;result["incidents"]=incidents;return result;
    }

    PackedInt32Array scene_cells(Rect2i region) const {
        PackedInt32Array out;
        if(!world) return out;
        const int n=world->map.len();
        const auto area=region.intersection({0,0,n,n});
        out.reserve(area.size.x*area.size.y*7);
        for(int y=area.position.y;y<area.get_end().y;++y)
        for(int x=area.position.x;x<area.get_end().x;++x) {
            const MapPoint p(x,y);
            const auto* t=world->map(p);
            const auto* c=t->reportingConstruction;
            int kind=t->group, span=1, flags=0, mask=0;
            if(c) {
                kind=c->point==p?c->constructionGroup->group:GROUP_USED;
                span=c->constructionGroup->size;
                if(auto* home=dynamic_cast<const Residence*>(c)) {
                    if(kind!=GROUP_USED && home->housingForm) kind=home->housingAppearance().group;
                    flags=home->hasElectricity();
                    if(c->point==p) {
                        if(home->local_population>0) flags|=4096; // occupied: seasonal children
                        else flags|=16384; // vacant: no lit residential windows
                        if(!home->hasElectricity()) flags|=8192; // warning independent of occupancy
                    }
                } else flags=c->commodityCount[STUFF_LOVOLT]>0;
                if(c->point==p) {
                    if(!dynamic_cast<const Residence*>(c) && c->missingElectricity()) flags|=8192; // same warning rule as the 2D edition
                    if(const auto* f=dynamic_cast<const Commune*>(c); f && (f->last_month_output>0 || f->monthly_stuff_made>0)) flags|=64;
                    if(const auto* f=dynamic_cast<const Organic_farm*>(c); f && (f->food_this_month>0 || f->food_last_month>0)) flags|=64;
                    if(const auto* f=dynamic_cast<const School*>(c); f && f->busy>=20) flags|=64;
                    if(const auto* f=dynamic_cast<const Mill*>(c); f && (f->working_days>0 || f->busy>0)) flags|=64;
                    if(const auto* f=dynamic_cast<const Windmill*>(c); f && (f->working_days>0 || f->busy>0)) flags|=64;
                    if(const auto* f=dynamic_cast<const Windpower*>(c); f && (f->working_days>0 || f->busy>0)) flags|=64;
                    if(const auto* f=dynamic_cast<const CityBusiness*>(c); f && f->operating) flags|=64;
                    if(const auto* f=dynamic_cast<const RiverIndustry*>(c); f && f->operating) flags|=64;
                    if(const auto* f=dynamic_cast<const Coal_power*>(c); f && (f->working_days>0 || f->busy>0)) flags|=64;
                    if(const auto* f=dynamic_cast<const IndustryLight*>(c); f && (f->working_days>0 || f->busy>0)) flags|=64;
                    if(const auto* f=dynamic_cast<const IndustryHeavy*>(c); f && f->output_level>0) flags|=64;
                    if(const auto* f=dynamic_cast<const Blacksmith*>(c); f && (f->working_days>0 || f->busy>0)) flags|=64;
                    if(const auto* f=dynamic_cast<const Pottery*>(c); f && (f->working_days>0 || f->busy>0)) flags|=64;
                    if(const auto* f=dynamic_cast<const Port*>(c); f && (f->working_days>0 || f->busy>0)) flags|=64;
                }
                if(kind==GROUP_AMUSEMENT_PARK && c->point==p)
                    mask=static_cast<const CityBusiness*>(c)->operating?1:0;
                if(kind==GROUP_MONUMENT) {
                    const auto* monument=static_cast<const Monument*>(c);
                    mask=std::clamp(monument->completion,0,100)/20;
                    if(monument->building_now && mask<5) flags|=64;
                }
                if(kind==GROUP_ROCKET) mask=static_cast<const RocketPad*>(c)->stage;
                if(kind==GROUP_OREMINE) {
                    const auto* mine=static_cast<const Oremine*>(c);
                    if(mine->working_days || mine->busy) flags|=64;
                }
                if(kind==GROUP_COALMINE) {
                    const auto* mine=static_cast<const Coalmine*>(c);
                    if(mine->working_days || mine->busy) flags|=64;
                }
                if(kind==GROUP_TIP) mask=std::clamp(static_cast<const Tip*>(c)->total_waste*3/MAX_WASTE_AT_TIP,0,2);
                if(t->is_transport() && (x+y)%4==0 &&
                    TrafficEra::motorVehicle(world->tech_level,MAX_TECH_LEVEL,0)) {
                    // Light only developed streets adjacent to an electricity consumer with power.
                    for(auto q:{p.n(),p.e(),p.s(),p.w()}) if(world->map.is_visible(q)) {
                        const auto* neighbor=world->map(q)->reportingConstruction;
                        if(neighbor && !world->map(q)->is_transport() && neighbor->commodityCount[STUFF_LOVOLT]>0)
                            flags|=128;
                    }
                }
                if(kind==GROUP_CITY_PARK) mask=static_cast<const Parkland*>(c)->tileStyle();
                if(kind==GROUP_FISHERY || kind==GROUP_PORT) {
                    std::array<int,4> shores{};
                    for(auto q:shorelineWater(*world,c->point,span))
                        if(world->map(q)->is_water()) ++shores[q.x>=x+span?0:q.y>=y+span?1:q.x<x?2:3];
                    mask=int(std::max_element(shores.begin(),shores.end())-shores.begin());
                }
                if(auto* civic=dynamic_cast<const CivicLandmark*>(c); civic && c->point==p){
                    if(civic->modern&&kind==GROUP_CITY_HALL) kind=207;
                    if(civic->ruined) kind=GROUP_BURNT;
                    if(civic->unrestFire) flags|=16;
                    if(civic->protesting()) flags|=32;
                }
                if(t->is_transport()) for(auto q:{p.e(),p.s(),p.w(),p.n()}) {
                    if(world->map.is_inside(q)&&world->map(q)->is_transport())
                        mask|=q.x>x?1:q.y>y?2:q.x<x?4:8;
                }
            }
            int id=y*n+x;
            if(world->transit.viaducts.count(id)) flags|=2;
            if(world->transit.tunnels.count(id)) flags|=4;
            if(world->overheadPowerLines.count(id)) flags|=8;
            if (t->is_water()) {
                for(auto q:{p.e(),p.s(),p.w(),p.n()}) {
                    if (world->map.is_inside(q) && !world->map(q)->is_water())
                        flags |= (q.x>x?1:q.y>y?2:q.x<x?4:8)<<8;
                }
                if (kind==GROUP_TREE || kind==GROUP_TREE2 || kind==GROUP_TREE3) kind=GROUP_WATER;
            }
            if(t->is_transport()) mask|=bridge_approaches(p)<<4;
            out.insert(out.end(),{x,y,int(t->group),kind,span,flags,mask});
        }
        return out;
    }

    // Rail consists use their actual staffed transit routes. Keep their
    // presentation independent of the shorter pedestrian simulation radius.
    PackedInt32Array rail_tiles(Rect2i region) {
        PackedInt32Array out;
        if(!world) return out;
        const int n=world->map.len();
        const auto bounds=region.intersection({0,0,n,n});
        const auto& evolution=world->evolution;
        auto actor=[&](const std::string& asset,MapPoint a,MapPoint b,float fraction,int height,int flags) {
            const auto it=extra_art.find(asset);
            if(it==extra_art.end() || !bounds.has_point({a.x,a.y})) return;
            const int dx=b.x-a.x,dy=b.y-a.y;
            const int direction=dx>0?0:dy>0?1:dx<0?2:3;
            for(int v : {a.x,a.y,it->second,direction,
                static_cast<int>(std::lround(fraction*(dx-dy)*64)),
                static_cast<int>(std::lround(fraction*(dx+dy)*32))-height,flags,6}) out.append(v);
        };
        for(const auto& route:world->transit.routes) {
            if(route.mode!=TransitSystem::RAIL || route.path.size()<2) continue;
            const int length=static_cast<int>(route.path.size())-1;
            {
                const auto start=route.path.front(), end=route.path.back();
                const unsigned seed=RailVisual::hash(unsigned(start.x+start.y*n)^unsigned(end.x+end.y*n)*2654435761u);
                const auto era=RailVisual::era(world->tech_level,MAX_TECH_LEVEL,seed);
                const int coaches=RailVisual::coaches(era,length);
                const float elapsed=evolution.visualTime/(RailVisual::steam(era)?900.f:620.f)+seed%29;
                const char* locomotive=era==RailVisual::Era::Steam?"Actor/steam":
                    era==RailVisual::Era::LateSteam?"Actor/late-steam":
                    era==RailVisual::Era::Diesel?"Actor/diesel":"Actor/train";
                for(int car=0;car<=coaches;++car) {
                    const auto pos=RailVisual::position(length,coaches,car,elapsed);
                    // Push-pull consist: coaches stay coupled and keep their
                    // orientation on the path even on the return journey.
                    actor(car?(RailVisual::steam(era)?"Actor/rail-coach":"Actor/modern-coach"):locomotive,
                          route.path[pos.segment],route.path[pos.segment+1],pos.fraction,0,512);
                }
            }
        }
        return out;
    }

    PackedInt32Array render_tiles(Rect2i region, bool hide_buildings, int layer) {
        PackedInt32Array result;
        if (!world) return result;
        const int n = world->map.len();
        const auto bounds = region.intersection({0, 0, n, n});
        using Record = std::array<int, 8>;
        std::vector<Record> base, objects;
        base.reserve(bounds.size.x * bounds.size.y);
        objects.reserve(base.capacity() / 2);
        const auto* green = ResourceGroup::resMap.at("Green");
        for (int y = bounds.position.y; y < bounds.get_end().y; ++y) {
            for (int x = bounds.position.x; x < bounds.get_end().x; ++x) {
                const auto& t = *world->map({x, y});
                const auto* ground = t.getTileResourceGroup();
                const bool tree = t.group == GROUP_TREE || t.group == GROUP_TREE2 || t.group == GROUP_TREE3;
                const auto* c = t.construction;
                const auto* site = t.reportingConstruction;
                const bool grass_pad = site && (site->constructionGroup->group == GROUP_AIRPORT ||
                    site->constructionGroup->group == GROUP_RACING_CIRCUIT ||
                    site->constructionGroup->group == GROUP_LARGE_WAREHOUSE ||
                    site->constructionGroup->group == GROUP_WINDMILL ||
                    site->constructionGroup->group == GROUP_AMUSEMENT_PARK);
                const auto* floor = tree || grass_pad || !ground ? green : ground;
                base.push_back({x, y, resource_id(floor), floor == green ? 0 : t.type, 0, 0, 0, 0});
                if (tree && !site && !hide_buildings)
                    objects.push_back({x, y, resource_id(ground), t.type, 0, 0, 0, 1});

                const int index = y * n + x;
                if (world->overheadPowerLines.count(index))
                    objects.push_back({x, y, resource_id(ResourceGroup::resMap.at("PowerLine")), 0, 0, 0, 0, 1});
                auto transit_track = [&](const std::set<int>& cells, int kind) {
                    if (!cells.count(index)) return;
                    const int neighbours = (x + 1 < n && cells.count(index + 1) ? 1 : 0) |
                        (y + 1 < n && cells.count(index + n) ? 2 : 0) |
                        (x > 0 && cells.count(index - 1) ? 4 : 0) |
                        (y > 0 && cells.count(index - n) ? 8 : 0);
                    objects.push_back({x, y, -1, neighbours, 0, 0, kind, 4});
                };
                if (layer == 2) transit_track(world->transit.tunnels, 2);
                transit_track(world->transit.viaducts, 3);
                if (!t.framesptr) continue;
                if (hide_buildings && c && c->constructionGroup->size > 1) continue;
                const auto* home = dynamic_cast<const Residence*>(c);
                const bool powered = home ? home->hasElectricity() : c && c->commodityCount[STUFF_LOVOLT] > 0;
                const bool occupied = !home || home->local_population > 0;
                const int flags = (powered ? 1 : 0) | (occupied ? 2 : 0);
                const int size = c ? c->constructionGroup->size : 1;
                for (const auto& f : *t.framesptr) {
                    if (f.frame < 0 || !f.resourceGroup || f.resourceGroup->graphicsInfoVector.empty()) continue;
                    const auto id = resource_id(f.resourceGroup);
                    if (id < 0) continue;
                    const bool is_main = c && &f == &*c->frameIt;
                    int animation = 1;
                    if (is_main && c->constructionGroup->group == GROUP_AMUSEMENT_PARK)
                        animation = static_cast<const CityBusiness*>(c)->operating ? 3 : 2;
                    if (is_main && c->constructionGroup->group == GROUP_FOOTBALL &&
                        static_cast<const Cricket*>(c)->matchInProgress) animation = 5;
                    const int offset = f.resourceGroup->is_vehicle ? 0 : size - 1;
                    const int frame = f.frame % static_cast<int>(f.resourceGroup->graphicsInfoVector.size());
                    objects.push_back({x + offset, y + offset, id, frame, f.move_x, f.move_y, flags, animation});
                }
            }
        }
        auto actor = [&](const std::string& asset, MapPoint a, MapPoint b, float fraction, int height, int flags,
                         int frame_offset = -1, int lane = 0, int kind = 6) {
            const auto it = extra_art.find(asset);
            if (it == extra_art.end() || !bounds.has_point({a.x, a.y})) return;
            const int dx = b.x - a.x, dy = b.y - a.y;
            const int direction = dx > 0 ? 0 : dy > 0 ? 1 : dx < 0 ? 2 : 3;
            const int frame = frame_offset < 0 ? direction : direction * 4 + frame_offset;
            objects.push_back({a.x, a.y, it->second, frame,
                static_cast<int>(std::lround(fraction * (dx - dy) * 64)) + lane,
                static_cast<int>(std::lround(fraction * (dx + dy) * 32)) - height,
                flags, kind});
        };
        const auto& civic = world->civic;
        const auto& evolution = world->evolution;
        const auto* fire = ResourceGroup::resMap.at("Fire");
        for (const auto& call : civic.incidents) {
            const int x = call.target % n, y = call.target / n;
            if (call.kind != CivicServices::FIRE_CALL || call.severity <= 0 ||
                !bounds.has_point({x, y}) || fire->graphicsInfoVector.empty()) continue;
            auto* building = world->map({x, y})->construction;
            if (!building || building->constructionGroup->group == GROUP_FIRE) continue;
            const int edge = building->constructionGroup->size - 1;
            objects.push_back({x + edge, y, resource_id(fire), evolution.visualTime / 100, 0, 0,
                std::clamp(56 + call.severity * 4, 56, 255), 7});
        }
        for (const auto& unit : civic.units) {
            if (unit.path.empty() || unit.step >= static_cast<int>(unit.path.size())) continue;
            const int here = unit.path[unit.step];
            const int next = unit.path[std::min(unit.step + 1, static_cast<int>(unit.path.size() - 1))];
            const bool motor = TrafficEra::motorVehicle(world->tech_level, MAX_TECH_LEVEL, unit.home);
            const auto target = std::find_if(civic.incidents.begin(), civic.incidents.end(),
                [&](const auto& call) { return call.id == unit.call; });
            const int cost = civic.terrainCost(*world, next, unit.home,
                unit.returning ? unit.home : (target == civic.incidents.end() ? next : target->target));
            const float fraction = here == next ? 0.0f : std::clamp(unit.credit / float(std::max(cost, 1)), 0.0f, 1.0f);
            const bool spray = unit.kind == CivicServices::FIRE_CALL && !unit.returning && here == next;
            const char* asset = unit.kind == CivicServices::FIRE_CALL ? (motor ? "Actor/firetruck" : "Actor/pumpwagon") :
                !motor ? "Actor/carriage" : unit.kind == CivicServices::MEDICAL_CALL ? "Actor/ambulance" : "Actor/policecar";
            actor(asset, {here % n, here / n}, {next % n, next / n}, fraction, 0, (motor ? 1 : 0) | (spray ? 2 : 0));
        }
        refresh_streets(bounds);
        for (const auto& traveler : street_actors) {
            const auto a = traveler.path[traveler.step], b = traveler.path[traveler.step + 1];
            if (!isStreetTile(*world,a) || !isStreetTile(*world,b)) continue;
            const float progress = static_cast<float>(traveler.progress);
            const bool motor = TrafficEra::motorVehicle(world->tech_level, MAX_TECH_LEVEL, traveler.appearance);
            if (traveler.vehicle) {
                const char* art = motor ? "Actor/car" : traveler.appearance % 2 ? "Actor/carriage" : "Actor/horse-walk";
                actor(art, a, b, progress, 0, 16 | (traveler.wait>0 ? 4 : 0));
            } else {
                const char* art = traveler.appearance % 2 ? "Actor/pedestrian" : "Actor/woman";
                actor(art, a, b, progress, 0, 0, static_cast<int>(progress * 8) % 4, 23);
            }
        }
        int route_index = 0;
        for (const auto& route : world->transit.routes) {
            ++route_index;
            if (route.path.size() < 2 || (route.mode == TransitSystem::METRO && layer != 2)) continue;
            const int length = static_cast<int>(route.path.size()) - 1;
            if(route.mode==TransitSystem::RAIL) continue;
            float progress = std::fmod(evolution.visualTime / (route.mode == TransitSystem::BUS ? 650.f : 420.f)
                                       + route_index * 4.f, 2.f * length);
            const bool reverse = progress > length;
            if (reverse) progress = 2.f * length - progress;
            const int step = std::min(length - 1, static_cast<int>(progress));
            const bool motor = TrafficEra::motorVehicle(world->tech_level, MAX_TECH_LEVEL, route_index * 37);
            const char* asset = route.mode == TransitSystem::CABLE ? "Actor/cable-car" : route.mode != TransitSystem::BUS ? "Actor/train" : motor ? "Actor/bus" : "Actor/carriage";
            actor(asset, route.path[step + reverse], route.path[step + !reverse],
                reverse ? 1.f - (progress - step) : (progress - step), route.mode == TransitSystem::CABLE ? 0 : route.mode == TransitSystem::ELEVATED ? 42 : 0, route.mode == TransitSystem::CABLE ? 4096 : route.mode == TransitSystem::BUS ? 0 : (512 | (route.mode == TransitSystem::ELEVATED ? 1024 : 0)));
        }
        const auto rails=rail_tiles(region);
        for(int i=0;i<rails.size();i+=8)
            objects.push_back({rails[i],rails[i+1],rails[i+2],rails[i+3],rails[i+4],rails[i+5],rails[i+6],rails[i+7]});
        auto boats = boat_tiles(region);
        for (int i=0;i<boats.size();i+=8)
            objects.push_back({boats[i],boats[i+1],boats[i+2],boats[i+3],boats[i+4],boats[i+5],boats[i+6],boats[i+7]});
        std::stable_sort(objects.begin(), objects.end(), [](const Record& a, const Record& b) {
            return std::pair(a[0] + a[1], a[0]) < std::pair(b[0] + b[1], b[0]);
        });
        result.resize((base.size() + objects.size()) * 8);
        auto* out = result.ptrw();
        for (const auto& record : base) out = std::copy(record.begin(), record.end(), out);
        for (const auto& record : objects) out = std::copy(record.begin(), record.end(), out);
        return result;
    }

    int resident_count() const {
        int housed = 0;
        if (world) for (auto* building : world->map.constructions) {
            if (GROUP_IS_RESIDENCE(building->constructionGroup->group))
                housed += static_cast<const Residence*>(building)->local_population;
        }
        return housed;
    }

    PackedByteArray analysis_overlay(int layer) const {
        PackedByteArray result;
        if(!world) return result;
        const int n=world->map.len();
        result.resize(n*n*4);
        auto* pixels=result.ptrw();
        std::fill(pixels,pixels+n*n*4,0);
        for(const auto& t:world->map) {
            if(!world->map.is_visible(t.point)) continue;
            auto* c=t.reportingConstruction;
            int band=0;
            if(layer==1) {
                if(t.is_water()) continue;
                const int score=world->evolution.valueAt(t.point);
                band=score<45?0:score<60?1:2;
            } else if(layer==6) band=t.pollution>=200?0:t.pollution>=50?1:2;
            else if(!c||c->isDead()) continue;
            else if(layer==2) {
                if(!CityEvolution::develops(c->constructionGroup->group))continue;
                band=c->development;
            } else if(layer==5) {
                const auto* home=dynamic_cast<const Residence*>(c);
                if(!home||!home->local_population)continue;
                band=home->hasElectricity()?2:0;
            } else if(layer==3||layer==4) {
                const auto item=layer==3?STUFF_GOODS:STUFF_LABOR;
                const int need=CityEvolution::dailyNeed(*c,item);
                if(need<=0)continue;
                band=c->commodityCount[item]>=need?2:0;
            } else continue;
            static const unsigned char colors[][4]={{242,64,67,164},{248,188,57,119},{52,215,145,129}};
            const int address=(t.point.y*n+t.point.x)*4;
            std::copy_n(colors[std::clamp(band,0,2)],4,pixels+address);
        }
        return result;
    }

    int64_t map_revision() const {
        map_overlay(0);
        return normal_map_generation;
    }
    PackedByteArray minimap() const { return map_overlay(0); }
    PackedByteArray map_overlay(int mode) const {
        PackedByteArray result;
        if (!world) return result;
        const int n = world->map.len();
        if(mode==0 && normal_map_cache.size()==n*n*3 && !world->isUpdated(World::Updatable::MAP))
            return normal_map_cache;
        result.resize(n * n * 3);
        auto* pixels = result.ptrw();
        for (const auto& tile : world->map) {
            const auto* group = tile.reportingConstruction ? tile.reportingConstruction->constructionGroup : tile.getTileConstructionGroup();
            int color = group->group == GROUP_WATER ? 0x30719a : GROUP_IS_BARE(group->group) ? 0x557249 :
                tile.is_transport() ? 0x9d9290 : GROUP_IS_RESIDENCE(group->group) ? 0xe2b26e : 0xb3c2a1;
            const auto* c=tile.reportingConstruction;
            auto* home=dynamic_cast<const Residence*>(c);
            if(mode && group->group!=GROUP_WATER){
                color=tile.is_transport()?0x817b70:0x35463c;
                auto coverage=[](bool on){return on?0x80ba69:0xc46146;};
                if(mode==1 && home) color=coverage(home->flags&FLAG_FED);
                if(mode==2 && home) color=coverage(home->flags&FLAG_EMPLOYED);
                if(mode==3 && c) color=coverage(home?home->hasElectricity():c->commodityCount[STUFF_LOVOLT]>0);
                if(mode>=4&&mode<=6) color=coverage(tile.flags&(mode==4?FLAG_FIRE_COVER:mode==5?FLAG_CRICKET_COVER:FLAG_HEALTH_COVER));
                if(mode==7) if(const auto* transport=dynamic_cast<const Transport*>(c)){
                    int peak=*std::max_element(transport->trafficCount.begin(),transport->trafficCount.end());
                    color=peak>500?0xd95a40:peak>100?0xd3aa56:peak>0?0x8fa957:0x82939a;
                }
                if(mode==8) color=tile.pollution>80?0xb94736:tile.pollution>30?0xd59543:tile.pollution>0?0xb7b768:0x52865c;
                if(mode==9) color=!world->coal_survey_done?0x000000:tile.coal_reserve>=COAL_RESERVE_SIZE/2?0x43ce49:tile.coal_reserve>0?0xe15d45:0x506059;
                if(mode==10) {
                    const int score=world->evolution.valueAt(tile.point);
                    color=score<45?0xf24043:score<60?0xf8bc39:0x34d791;
                }
            }
            if(mode>=11 && mode<11+STUFF_COUNT) {
                const auto commodity=static_cast<Commodity>(mode-11);
                auto* building=tile.reportingConstruction;
                const float level=building?building->tellstuff(commodity,-1):-1;
                if(level<0) {
                    const int grey=(((color>>16)&255)+((color>>8)&255)+(color&255))/3;
                    color=(grey<<16)|(grey<<8)|grey;
                } else {
                    float fill=std::clamp(level/TRANSPORT_QUANTA,0.0f,1.0f);
                    if(commodity==STUFF_WASTE) fill=1-fill;
                    const auto rule=building->constructionGroup->commodityRuleCount[commodity];
                    const float red=rule.take?std::max(0.f,1.f-2.25f*fill):0.f;
                    const float blue=rule.give?std::max(0.f,1.f-2.25f*(1.f-fill)):0.f;
                    const float green=1-red-blue;
                    color=(int(255*red)<<16)|(int(255*green)<<8)|int(255*blue);
                }
            }
            if(mode==9 && !world->coal_survey_done) color=0;
            const int address = (tile.point.y * n + tile.point.x) * 3;
            pixels[address] = color >> 16;
            pixels[address + 1] = color >> 8;
            pixels[address + 2] = color;
        }
        if(mode==0) {
            normal_map_cache=result;
            world->clearUpdated(World::Updatable::MAP);
            ++normal_map_generation;
        }
        return result;
    }

    void set_policy(const String& key, int value) {
        if (!world) return;
        auto& e = world->evolution;
        auto& c = world->civic;
        if (key == "pedestrians") e.pedestrians = value != 0;
        else if (key == "district_outlines") e.districtOutlines = value != 0;
        else if (key == "traffic") street_traffic = value != 0;
        else if (key == "sky") e.skyMode = std::clamp(value, 0, 2);
        else if (key == "weather") e.weatherMode = std::clamp(value, 0, 5);
        else if (key == "mayor") {
            if (!value && e.fullAutonomy) e.setFullAutonomy(*world, false);
            e.mayorMode = value ? 2 : 0;
        } else if (key == "autonomy") e.setFullAutonomy(*world, value != 0);
        else if (key == "mayor_budget") e.mayorBudget = std::clamp(value, 5000, 1000000);
        else if (key == "mayor_scope_city") e.setMayorScopeCity();
        else if (key == "mayor_district" && value >= 0 && value < static_cast<int>(e.districts.size())) e.setMayorScopeDistrict(value);
        else if (key == "mayor_pace") e.mayorPace = std::clamp(value, 1, 3);
        else if (key == "mayor_roads") e.mayorRoads = value != 0;
        else if (key == "mayor_parks") e.mayorParks = value != 0;
        else if (key == "mayor_services") e.mayorServices = value != 0;
        else if (key == "plan_action") {
            if (value == 0) e.approvePlan(*world);
            else if (value == 1) e.rejectPlan(*world);
            else if (value == 2 && e.planState == CityEvolution::PLAN_PROPOSED) e.changePlanFocus(*world);
        } else if (key == "advisor_focus") e.suggestFocus(*world, std::clamp(value,1,int(CityEvolution::LAST_FOCUS)));
        else if (key == "plan_budget") e.adjustPlanBudget(*world, value);
        else if (key == "plan_auto") {
            e.planAuto = value != 0;
            if (e.planAuto && e.mayorMode && e.planState == CityEvolution::PLAN_PROPOSED) e.approvePlan(*world);
        } else if (key.rfind("fare_",0)==0 && key.length() == 6) {
            const int index = int(key[5])-48;
            if (index >= 0 && index < TransitSystem::MODE_COUNT) world->transit.fares[index] = std::clamp(value, 0, TransitSystem::MaxFare);
        } else if (key == "airport_fare") e.airportFare = std::clamp(value,0,CityEvolution::maxAirportFare);
        else if (key == "assess_land") e.assessLand(*world);
        else if (key == "refresh_transit") world->transit.update(*world,false);
        else if (key == "goods_tax") { c.autoTax=false; c.taxNote.clear(); world->money_rates.goods_tax=std::clamp(value,0,20); }
        else if (key == "social") world->money_rates.dole=std::clamp(value,0,100);
        else if (key == "tax_ceiling") c.taxCeiling=std::clamp(value,5,e.incomeTaxLimit);
        else if (key == "reserve") c.reserve=std::clamp(value,25000,1000000);
        else if (key == "bank_rate") c.bankRate=std::clamp(value,1,25);
        else if (key == "flu") { world->flu.enabled=value!=0; if(!world->flu.enabled) world->flu.clear(); }
        else if (key == "tax_referendum") { if(e.incomeTaxLimit<CityEvolution::MaxTaxLimit) e.taxReferendum=value!=0; }
        else if (key == "season_running") season_running = value != 0;
        else if (key == "season_choice" && value >= -1 && value <= 4) {
            if (value == 4 && !e.quickSeasons) e.quickSeasonClock = 0;
            e.quickSeasons = value == 4;
            e.seasonChoice = value == 4 ? -1 : value;
        }
        else if (key == "quick_seasons") { e.quickSeasons=value!=0; if(e.quickSeasons) e.quickSeasonClock=e.season*120000; }
        else if (key == "auto_tax") {
            c.autoTax = value != 0;
            if (c.autoTax) c.applyRecommendedTax(*world);
            else c.taxNote="Automatic taxes stopped. The rate stays where it is.";
        }
        else if (key == "auto_budget") {
            c.autoBudget = value != 0;
            if (c.autoBudget) c.adjustFunding(*world, true);
        } else if (key == "tax") {
            c.autoTax = false;
            c.taxNote.clear();
            world->money_rates.income_tax = std::clamp(value, 0, e.incomeTaxLimit);
        } else if (key.rfind("fund_",0)==0 && key.length() == 6) {
            const int index = int(key[5])-48;
            if (index < 0 || index >= 4) return;
            c.autoBudget = false;
            c.budget[index] = std::clamp(value, 0, 200);
        }
    }

    void set_mayor_zone(Vector2i a, Vector2i b) {
        if (world) world->evolution.setMayorScopeZone(*world, a.x, a.y, b.x, b.y);
    }

    void set_focus(Vector2i tile) {
        if (world && world->map.is_inside(point(tile))) world->map.recentPoint = point(tile);
    }

    void rename_city(const String& name) {
        if (world) world->evolution.renameCity(utf8(name));
    }

    Dictionary sidebar_report() const {
        Dictionary out;
        if (!world) return out;
        const auto& st = world->stats;
        const auto& r = st.income;
        const auto& e = st.expenses;
        const auto& p = st.population;
        const auto& h = st.history;
        const auto& su = st.sustainability;
        const long long revenue = -1LL*(r.income_tax.stat+r.coal_tax.stat+r.goods_tax.stat+r.export_tax.stat+r.transit_fares.stat+r.service_revenue.stat+r.bank_interest.stat+r.recovered_funds.stat);
        const long long others = 0LL+e.windmill.stat+e.university.stat+e.recycle.stat+e.deaths.stat+e.health.stat+e.rockets.stat+e.school.stat+e.church.stat+e.police.stat+e.courts.stat+e.corruption.stat+e.bank_losses.stat+e.firestation.stat+e.cricket.stat+e.interest.stat;
        Array cash;
        for (long long v : std::array<long long,10>{-1LL*r.income_tax.stat,-1LL*r.coal_tax.stat,-1LL*r.goods_tax.stat,
            -1LL*r.export_tax.stat-r.transit_fares.stat,-1LL*r.service_revenue.stat-r.bank_interest.stat-r.recovered_funds.stat,
            e.unemployment.stat,e.transport.stat,e.import.stat,others,revenue-e.unemployment.stat-e.transport.stat-e.import.stat-others}) cash.append(v);
        out["cash"] = cash;
        const auto& ledger = world->civic;
        out["has_month"] = ledger.hasMonthlyHistory;
        out["receipts"] = ledger.lastMonth.revenue;
        out["expenses"] = ledger.lastMonth.operating;
        out["mtd_receipts"] = ledger.monthToDate.revenue;
        out["mtd_expenses"] = ledger.monthToDate.operating;
        out["balance"] = world->total_money;
        out["outstanding"] = ledger.missingFunds;
        Array costs;
        for (long long v : std::array<long long,11>{world->total_time/NUMOF_DAYS_IN_YEAR-1,e.interest.stat,0LL+e.school.stat+e.church.stat,e.university.stat,e.deaths.stat,e.windmill.stat,e.health.stat,e.rockets.stat,0LL+e.firestation.stat+e.police.stat+e.courts.stat,e.cricket.stat,e.recycle.stat}) costs.append(v);
        out["costs"] = costs;
        auto yearly=[](const auto& q){return std::accumulate(q.begin(),q.begin()+std::min<size_t>(12,q.size()),0);};
        PackedInt32Array pop;
        for (int v : std::array<int,9>{p.population_m.stat/NUMOF_DAYS_IN_MONTH,p.housed_m.stat/NUMOF_DAYS_IN_MONTH,(p.population_m.stat-p.housed_m.stat)/NUMOF_DAYS_IN_MONTH,int(st.groupCount[GROUP_SHANTY]),p.unemployed_m.stat/NUMOF_DAYS_IN_MONTH,p.starving_m.stat/NUMOF_DAYS_IN_MONTH,yearly(h.births),yearly(h.deaths),yearly(h.unnat_deaths)}) pop.append(v);
        out["population"] = pop;
        Array stock;
        for (auto commodity : {STUFF_FOOD,STUFF_LABOR,STUFF_GOODS,STUFF_COAL,STUFF_ORE,STUFF_STEEL}) {
            const auto& inv = h.inventory[commodity];
            if (commodity == STUFF_GOODS || commodity == STUFF_LABOR) {
                const int ready = commodity==STUFF_GOODS?CityEvolution::goodsReadiness(*world):CityEvolution::laborReadiness(*world);
                stock.append(ready < 0 ? -1.0 : ready/10.0);
            } else stock.append(inv.empty()||!inv.front().capacity ? 0.0 : 100.0*inv.front().amount/inv.front().capacity);
        }
        out["stock"] = stock;
        out["tech"] = h.tech.empty() ? 0.0 : h.tech.front()/10000.0;
        out["money"] = h.money.empty() ? 0 : h.money.front();
        out["residents"] = h.pop.empty() ? 0 : h.pop.front()/NUMOF_DAYS_IN_MONTH;
        Array graph;
        for (const auto* q : {&h.pop,&h.nojobs,&h.starve,&h.ppool}) {
            PackedInt32Array series;
            for (size_t i=0;i<std::min<size_t>(256,q->size());++i) series.append((*q)[i]);
            graph.append(series);
        }
        out["history"] = graph;
        Array sustain;
        for (float value : {float(su.mining_years)/SUST_ORE_COAL_YEARS_NEEDED,float(su.trade_years)/SUST_PORT_YEARS_NEEDED,float(su.money_years)/SUST_MONEY_YEARS_NEEDED,float(su.population_years)/SUST_POP_YEARS_NEEDED,float(su.tech_years)/SUST_TECH_YEARS_NEEDED,float(su.fire_years)/SUST_FIRE_YEARS_NEEDED}) sustain.append(value);
        out["sustain"] = sustain;
        return out;
    }

    Array districts() const {
        Array result;
        if (!world) return result;
        const auto& evolution = world->evolution;
        for (int i = 0; i < static_cast<int>(evolution.districts.size()); ++i) {
            const auto& district = evolution.districts[i];
            Dictionary entry;
            entry["name"] = gd(district.name);
            entry["type"] = district.type;
            entry["start"] = Vector2i(district.x0, district.y0);
            entry["end"] = Vector2i(district.x1, district.y1);
            entry["description"] = gd(evolution.describeDistrict(i));
            result.append(entry);
        }
        return result;
    }

    bool add_district(int type, Vector2i a, Vector2i b, const String& name) {
        return world && world->evolution.addDistrict(*world, type, a.x, a.y, b.x, b.y, utf8(name));
    }

    void edit_district(int index, int type, const String& name) {
        if (!world) return;
        if (type == 0) world->evolution.removeDistrict(index);
        else {
            world->evolution.renameDistrict(index, utf8(name));
            world->evolution.retypeDistrict(*world, index, type);
        }
    }

    PackedStringArray plan_lines() const {
        PackedStringArray result;
        if (world) for (const auto& line : world->evolution.planLines(*world)) result.append(gd(line));
        return result;
    }

    Array cabinet() const {
        Array rows;
        if(world) for(const auto& report:world->evolution.advisorReports(*world)){
            Dictionary item;
            item["office"]=report.office;
            item["name"]=report.name;
            item["headline"]=report.headline;
            item["guidance"]=gd(report.guidance);
            item["opening"]=gd(report.opening);
            item["recommendation"]=gd(report.recommendation);
            item["summary"]=gd(report.summary);
            item["portrait"]=report.portrait;
            item["severity"]=report.severity;
            item["focus"]=report.focus;
            item["focus_name"]=gd(CityEvolution::focusName(report.focus));
            Array issues;
            for(const auto& a:report.issues) {
                Dictionary issue;
                issue["title"]=gd(a.title); issue["text"]=gd(a.text);
                issue["severity"]=a.severity;
                Array locations;
                for(const auto& pos:a.locations) locations.append(Vector2i(pos.x,pos.y));
                issue["locations"]=locations; issues.append(issue);
            }
            item["issues"]=issues;
            rows.append(item);
        }
        return rows;
    }
    Array advice() const {
        Array result;
        if (world) for (const auto& advice : world->evolution.advise(*world)) {
            Dictionary entry;
            entry["title"] = gd(advice.title);
            entry["severity"] = advice.severity;
            entry["text"] = gd(advice.text);
            Array locations;
            for (const auto& p : advice.locations) locations.append(Vector2i(p.x, p.y));
            entry["locations"] = locations;
            result.append(entry);
        }
        return result;
    }

    Dictionary workforce() const {
        Dictionary data;
        if (!world) return data;
        const auto& e = world->evolution;
        data["technicians"] = e.technicians;
        data["engineers"] = e.engineers;
        data["technicians_needed"] = e.techNeed;
        data["engineers_needed"] = e.engNeed;
        data["technicians_trained"] = e.techTrainedMonth;
        data["engineers_trained"] = e.engTrainedMonth;
        data["workers_lost"] = e.skilledLeftMonth;
        data["factories"] = e.lightFactories + e.heavyFactories;
        data["campuses"] = e.campuses;
        data["factory_speed"] = e.industrySpeed() / 10.0;
        data["campus_speed"] = e.campusSpeed() / 10.0;
        data["schools_working"] = e.schoolsWorking;
        data["universities_working"] = e.universitiesWorking;
        return data;
    }

    String park_check(Vector2i a, Vector2i b) const {
        if (!world) return "Open a city first.";
        const auto first = a.min(b), last = a.max(b);
        if (!world->map.is_visible(point(first)) || !world->map.is_visible(point(last)))
            return "Keep the park inside the city map.";
        const long long area = 1LL * (last.x - first.x + 1) * (last.y - first.y + 1);
        Message::ptr reason;
        if (!cityParkGroup.can_build(*world, reason) ||
            world->total_money < area * cityParkGroup.getCosts(*world))
            return "The treasury cannot cover this park. Try a smaller area.";
        for (int y = first.y; y <= last.y; ++y)
            for (int x = first.x; x <= last.x; ++x)
                if (!cityParkGroup.can_build_here(*world, {x, y}, reason))
                    return "Parks need clear land. Buildings and water block placement.";
        return {};
    }

    String build_park(Vector2i a, Vector2i b) {
        const auto error = park_check(a, b);
        if (!error.empty()) return error;
        const auto first = a.min(b), last = a.max(b);
        const auto center = (first + last) / 2;
        try {
            for (int y = first.y; y <= last.y; ++y) {
                for (int x = first.x; x <= last.x; ++x) {
                    const MapPoint tile{x, y};
                    world->buildConstruction(cityParkGroup, tile);
                    const int style = x == center.x && y == center.y ? 4
                        : x == center.x ? 1 : y == center.y ? 2 : 0;
                    static_cast<Parkland*>(world->map(tile)->reportingConstruction)->setParkTile(style);
                }
            }
        } catch (const Message::Exception& e) {
            return message_text(e.getMessage());
        } catch (const std::exception& e) {
            return String(e.what());
        }
        return {};
    }

    Dictionary survey_info(int group) const {
        Dictionary info;
        if (!world || (group != GROUP_COALMINE && !isDepositIndustry(group))) return info;
        const bool coal = group == GROUP_COALMINE;
        const bool done = coal ? bool(world->coal_survey_done) : depositSurveyDone(*world, group);
        const int cost = coal ? 1000000 : depositSurveyCost(group);
        info["done"] = done;
        info["cost"] = cost;
        info["funded"] = coal || world->total_money >= cost;
        const auto* spec = tool_group(group);
        info["qualified"] = spec && world->tech_level >= spec->tech;
        return info;
    }

    String buy_survey(int group) {
        const auto info = survey_info(group);
        if (info.is_empty()) return "Choose a mineral survey.";
        if (bool(info["done"])) return {};
        if (group != GROUP_COALMINE && !bool(info["qualified"])) return "Raise your technology level to unlock this survey.";
        if (!bool(info["funded"])) return "The city does not have enough cash for this survey.";
        try {
            if (group == GROUP_COALMINE) world->do_coal_survey();
            else surveyDeposit(*world, group);
        } catch (const Message::Exception& e) {
            return message_text(e.getMessage());
        } catch (const std::exception& e) {
            return String(e.what());
        }
        return {};
    }

    PackedInt32Array deposit_tiles(Rect2i region, int group) const {
        PackedInt32Array result;
        const auto info = survey_info(group);
        if (info.is_empty() || !bool(info["done"])) return result;
        const int n = world->map.len();
        const auto bounds = region.intersection({1, 1, n - 2, n - 2});
        for (int y = bounds.position.y; y < bounds.get_end().y; ++y) {
            for (int x = bounds.position.x; x < bounds.get_end().x; ++x) {
                const MapPoint tile{x, y};
                const int amount = group == GROUP_COALMINE ? world->map(tile)->coal_reserve
                    : int(hasResourceDeposit(*world, tile, group));
                if (amount <= 0) continue;
                result.append(x);
                result.append(y);
                result.append(group != GROUP_COALMINE || amount >= COAL_RESERVE_SIZE / 2);
            }
        }
        return result;
    }

    bool launch_rocket(Vector2i tile) {
        auto* rocket = dynamic_cast<RocketPad*>(at(tile));
        if (!rocket || rocket->stage != RocketPad::AWAITING) return false;
        rocket->launch_rocket();
        return true;
    }

    Array port_history(Vector2i tile, int months) const {
        Array result;
        const auto* port = dynamic_cast<const Port*>(at(tile));
        if (!port) return result;
        const int end = (world->total_time + 1) / NUMOF_DAYS_IN_MONTH;
        const int start = std::max(0, end - std::clamp(months, 1, Port::historyMonths));
        for (auto it = port->tradeHistory.begin(); it != port->tradeHistory.end(); ++it) {
            if (it->month < start || it->month >= end) continue;
            Dictionary row;
            row["month"] = it->month;
            row["imports"] = it->imports;
            row["exports_cents"] = it->exportCents;
            PackedInt32Array imported, exported;
            for (int k = STUFF_INIT; k < STUFF_COUNT; ++k) {
                imported.append(it->imported[k]);
                exported.append(it->exported[k]);
            }
            row["imported"] = imported;
            row["exported"] = exported;
            result.append(row);
        }
        return result;
    }

    bool port_trade(Vector2i tile, int commodity, int mode) {
        auto* port = dynamic_cast<Port*>(at(tile));
        if (!port || !port_product(commodity) || mode < 0 || mode > 2) return false;
        auto& rule = port->commodityRuleCount[commodity];
        rule.take = mode == 1;
        rule.give = mode == 2;
        return true;
    }
};
} // namespace godot

#ifdef _WIN32
#define CE_EXPORT __declspec(dllexport)
#else
#define CE_EXPORT __attribute__((visibility("default")))
#endif
extern "C" CE_EXPORT GDExtensionBool city_evolution_library_init(GDExtensionInterfaceGetProcAddress proc,
    GDExtensionClassLibraryPtr library,GDExtensionInitialization* init) {
    api=proc;lib=library;
    init->minimum_initialization_level=GDEXTENSION_INITIALIZATION_SCENE;
    init->initialize=[](void*,GDExtensionInitializationLevel level){
        if(level!=GDEXTENSION_INITIALIZATION_SCENE)return;
        Name cls("CityEvolutionEngine"),base("RefCounted");
        GDExtensionClassCreationInfo4 info{};
        info.is_exposed=true;
        info.create_instance_func=[](void*,GDExtensionBool){
            Name parent("RefCounted"),type("CityEvolutionEngine");
            auto obj=PROC(ClassdbConstructObject,"classdb_construct_object")(&parent);
            PROC(ObjectSetInstance,"object_set_instance")(obj,&type,new CityEvolutionEngine());
            return obj;
        };
        info.free_instance_func=[](void*,void* ptr){delete static_cast<CityEvolutionEngine*>(ptr);};
        PROC(ClassdbRegisterExtensionClass4,"classdb_register_extension_class4")(lib,&cls,&base,&info);
        CityEvolutionEngine::_bind_methods();
    };
    init->deinitialize=[](void*,GDExtensionInitializationLevel level){
        if(level!=GDEXTENSION_INITIALIZATION_SCENE)return;
        Name cls("CityEvolutionEngine");
        PROC(ClassdbUnregisterExtensionClass,"classdb_unregister_extension_class")(lib,&cls);
    };
    return true;
}

// SPDX-License-Identifier: GPL-2.0-or-later
#pragma once
#include "groups.hpp"

// Daily fixed charges, shared by simulation and UI estimates.
inline int facilityUpkeep(int group) {
    switch (group) {
        case GROUP_BUS_STOP: return 4;
        case GROUP_BUS_TERMINAL: return 18;
        case GROUP_RAIL_STATION: return 35;
        case GROUP_METRO_STATION: return 40;
        case GROUP_ELEVATED_STATION: return 45;
        case GROUP_CABLE_STATION: return 28;
        case GROUP_LARGE_WAREHOUSE: return 18;
        case GROUP_WAREHOUSE: return 6;
        case GROUP_DELIVERY_HUB: return 3;
        default: return 0;
    }
}

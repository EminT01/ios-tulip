#pragma once
#include <stdint.h>

/*
 * Gold cluster clock control (from ios-lavender/shim/shim.c) for SDM636/SDM660.
 * L * 19.2 MHz:
 *   L=58  -> 1113.6 MHz
 *   L=80  -> 1536.0 MHz
 *   L=91  -> 1747.2 MHz (safe default at stock 868 mV boot rail, within SDM636 1804 MHz spec)
 *   L=94  -> 1804.8 MHz (SDM636 stock top)
 *   L=115 -> 2208.0 MHz (requires higher rail voltage, SDM660)
 */
void osm_200mhz(void);
int gold_set_l(uint32_t l);
uint32_t gold_clock_ladder(uint32_t target_l);

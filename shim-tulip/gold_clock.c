/*
 * Gold cluster OSM + PLL clock bring-up for Qualcomm SDM636/SDM660.
 * Ported from zaken9090/ios-lavender (shim/shim.c) to fix the 600 MHz boot cap.
 */
#include <stdint.h>
#include "gold_clock.h"

#define OSM_CLK_CMD	0x179d112cUL
#define OSM_CLK_CFG	0x179d1130UL
#define GOLD_RCG_CMD	0x17811050UL
#define GOLD_RCG_CFG	0x17811054UL
#define PLL_GOLD_BASE	0x17816000UL

static inline uint32_t g_rd32(uintptr_t a) { return *(volatile uint32_t *)a; }
static inline void g_wr32(uintptr_t a, uint32_t v)
{
	__asm__ volatile("dsb sy" ::: "memory");
	*(volatile uint32_t *)a = v;
	__asm__ volatile("dsb sy" ::: "memory");
}

static void delay_us(uint32_t us)
{
	uint64_t ticks = ((uint64_t)us * 192ULL) / 10ULL;
	uint64_t start;
	__asm__ volatile("mrs %0, cntvct_el0" : "=r"(start));
	while (1) {
		uint64_t now;
		__asm__ volatile("mrs %0, cntvct_el0" : "=r"(now));
		if (now - start >= ticks)
			break;
	}
}

void osm_200mhz(void)
{
	g_wr32(OSM_CLK_CFG, (1U << 8) | 2U);	/* GPLL0 / 1.5 -> 200 MHz */
	g_wr32(OSM_CLK_CMD, 3U);		/* UPDATE | ROOT_EN */
	for (int i = 0; i < 100000 && (g_rd32(OSM_CLK_CMD) & 1U); i++)
		;
}

static void gold_rcg_source(uint32_t src)
{
	uint32_t cfg = g_rd32(GOLD_RCG_CFG);
	g_wr32(GOLD_RCG_CFG, (cfg & ~0x71fU) | (src << 8) | 1U);
	g_wr32(GOLD_RCG_CMD, 3U);
	for (int i = 0; i < 100000 && (g_rd32(GOLD_RCG_CMD) & 1U); i++)
		;
}

int gold_set_l(uint32_t l)
{
	if (l < 16U || l > 115U)
		return -1;

	/* Park Gold on GPLL0 (600 MHz, source 4) while reprogramming its PLL */
	gold_rcg_source(4U);

	g_wr32(PLL_GOLD_BASE + 0x00, 0U);
	g_wr32(PLL_GOLD_BASE + 0x04, l);
	g_wr32(PLL_GOLD_BASE + 0x00, 2U);
	delay_us(1000);
	g_wr32(PLL_GOLD_BASE + 0x00, 6U);
	delay_us(1000);
	g_wr32(PLL_GOLD_BASE + 0x00, 7U);

	int locked = 0;
	for (int i = 0; i < 100000; i++) {
		if (g_rd32(PLL_GOLD_BASE + 0x2c) & (1U << 16)) {
			locked = 1;
			break;
		}
	}
	if (!locked)
		return -2;

	/* Switch back to Gold's own PLL (source 3) */
	gold_rcg_source(3U);
	return 0;
}

uint32_t gold_clock_ladder(uint32_t target_l)
{
	static const uint32_t steps[] = { 58U, 80U, 91U };
	osm_200mhz();

	for (unsigned i = 0; i < sizeof(steps) / sizeof(steps[0]); i++) {
		if (steps[i] < target_l) {
			if (gold_set_l(steps[i]) != 0)
				return steps[i];
		}
	}
	if (gold_set_l(target_l) != 0)
		return 0;
	return target_l;
}

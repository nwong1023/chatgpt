#ifndef MUSIC_ALARM_BRIDGING_HEADER_H
#define MUSIC_ALARM_BRIDGING_HEADER_H
#include <stdint.h>
int32_t music_alarm_valid_time(int32_t hour, int32_t minute);
uint32_t music_alarm_day_mask(uint32_t days);
#endif

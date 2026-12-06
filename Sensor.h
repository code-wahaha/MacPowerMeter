#ifndef SENSOR_H
#define SENSOR_H
double mp_system_watts(void);
double mp_fan_rpm(unsigned index);
int mp_supply(void);
void mp_close(void);
#endif

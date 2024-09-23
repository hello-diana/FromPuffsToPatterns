#ifndef MMC5633_H_
#define MMC5633_H_


#include <Arduino.h>
#include <Wire.h>
#ifdef __cplusplus
extern "C"
{
#endif
    //Glue I2C functions below
    void i2c_write(uint8_t addr, uint8_t reg, uint8_t data){
        Wire.beginTransmission(addr);
        Wire.write(reg);
        Wire.write(data);
        Wire.endTransmission();
    }
    void i2c_read(uint8_t addr, uint8_t reg, uint8_t *data, uint8_t len){
        Wire.beginTransmission(addr);
        Wire.write(reg);
        Wire.endTransmission(false);
        Wire.requestFrom(addr, len);
        if(Wire.available() == 9)
        {
          for(int i = 0; i < len; i++){
            data[i] = Wire.read();
        } 
        }
        
        Wire.endTransmission();
    }
    bool i2c_begin(){
        Wire.begin();
        return true;
    }
    //End Glue I2C functions

    #define MMC5633_DEFAULT_ADDRESS 0x30 //!< Default address
    #define MMC5633_CHIP_ID 0x10 
    #define MMC5633_DEFAULT_RATE 100

    uint8_t mmc5633_ctrl2_cache = 0;
    uint8_t mmc5633_odr_cache = 0;
    typedef enum {
        MMC5633_PRODUCT_ID = 0x39,
        MMC5633_CTRL0_REG = 0x1B,
        MMC5633_CTRL1_REG = 0x1C,
        MMC5633_CTRL2_REG = 0x1D,
        MMC5633_STATUS_REG = 0x18,
        MMC5633_OUT_TEMP = 0x09,
        MMC5633_OUT_X_L = 0x00,
        MMC5633_ODR_REG = 0x1A,

    } mmc5633_register_t;

    void mmc5633_set_reset(){
        i2c_write(MMC5633_DEFAULT_ADDRESS, MMC5633_CTRL0_REG, 0x08);
        i2c_write(MMC5633_DEFAULT_ADDRESS, MMC5633_CTRL0_REG, 0x10);
    }

    void mmc5633_set_continuous(uint8_t mode){
        if(mode)
        {
            i2c_write(MMC5633_DEFAULT_ADDRESS, MMC5633_CTRL0_REG, 0x80);
            mmc5633_ctrl2_cache |= 0x10;
        }
        else
        {
            mmc5633_ctrl2_cache &= ~0x10;

        }
        i2c_write(MMC5633_DEFAULT_ADDRESS, MMC5633_CTRL2_REG, mmc5633_ctrl2_cache);
    }

    void mmc5633_set_data_rate(uint16_t rate){

        if(rate > 255)
        {
            rate = 1000;
        }
        mmc5633_odr_cache = rate;

        if(rate == 1000)
        {
            i2c_write(MMC5633_DEFAULT_ADDRESS, MMC5633_ODR_REG, 255);
            mmc5633_ctrl2_cache |= 0x80;
            i2c_write(MMC5633_DEFAULT_ADDRESS, MMC5633_CTRL2_REG, mmc5633_ctrl2_cache);
        }
        else
        {
            i2c_write(MMC5633_DEFAULT_ADDRESS, MMC5633_ODR_REG, rate);
            mmc5633_ctrl2_cache &= ~0x80;
            i2c_write(MMC5633_DEFAULT_ADDRESS, MMC5633_CTRL2_REG, mmc5633_ctrl2_cache);
        }
    }

    bool mmc5633_init(){

        if(!i2c_begin()){
            return false;
        }

        //Check product ID
        uint8_t id;
        i2c_read(MMC5633_DEFAULT_ADDRESS, MMC5633_PRODUCT_ID, &id, 1);
        if(id != MMC5633_CHIP_ID){
            return false;
        }

        //Set continuous mode
        mmc5633_set_continuous(1);

        //Set data rate
        mmc5633_set_data_rate(MMC5633_DEFAULT_RATE);
        
        return true;

    }
    
    void mmc5633_read(double *x, double *y, double *z){
        uint8_t data[9];
        i2c_write(MMC5633_DEFAULT_ADDRESS, MMC5633_CTRL0_REG, 0x21);
        // delay(10);
        i2c_read(MMC5633_DEFAULT_ADDRESS, MMC5633_OUT_X_L, data, 9);
        uint32_t t_x, t_y, t_z;
        t_x = (uint32_t)((data[0] << 12) | (data[1] << 4) | (data[6] >> 4));
        t_y = (uint32_t)((data[2] << 12) | (data[3] << 4) | (data[7] >> 4));
        t_z = (uint32_t)((data[4] << 12) | (data[5] << 4) | (data[8] >> 4));

        t_x -= (uint32_t)1 << 19;
        t_y -= (uint32_t)1 << 19;
        t_z -= (uint32_t)1 << 19;

        //Convert bits to mG
        //LSB is 0.0625 mG

        *x = t_x * 0.0625;
        *y = t_y * 0.0625;
        *z = t_z * 0.0625;

    }

    void mmc5633_reset(){
        i2c_write(MMC5633_DEFAULT_ADDRESS, MMC5633_CTRL1_REG, 0x80);
        mmc5633_ctrl2_cache =0;
        mmc5633_set_reset();

    }

    
    bool mmc5633_is_continuous(){
        return mmc5633_ctrl2_cache & 0x10;
    }

    uint16_t mmc5633_get_data_rate(){
        return mmc5633_ctrl2_cache;
    }

   

    // void mmc5633_set_mode(uint8_t mode);
    // uint8_t mmc5633_get_mode();

#ifdef __cplusplus
}
#endif

#endif
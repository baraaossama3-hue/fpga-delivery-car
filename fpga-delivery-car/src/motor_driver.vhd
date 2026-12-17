library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity motor_driver is
    generic (
        PWM_PERIOD : natural := 20_000;  -- 5 kHz PWM @ 100 MHz
        PWM_DUTY   : natural := 18_000   -- 90% duty cycle (~10V effective)
    );
    port (
        clk       : in  std_logic;
        rst       : in  std_logic;
        motor_en  : in  std_logic;
        motor_dir : in  std_logic;  -- '1' = Forward, '0' = Reverse
        ena       : out std_logic;
        enb       : out std_logic;
        in1       : out std_logic;
        in2       : out std_logic;
        in3       : out std_logic;
        in4       : out std_logic
    );
end entity motor_driver;

architecture behavioral of motor_driver is
    signal pwm_cnt : natural range 0 to PWM_PERIOD - 1 := 0;
    signal pwm_sig : std_logic := '0';
begin
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' or motor_en = '0' then
                pwm_cnt <= 0;
                pwm_sig <= '0';
            else
                if pwm_cnt = PWM_PERIOD - 1 then
                    pwm_cnt <= 0;
                else
                    pwm_cnt <= pwm_cnt + 1;
                end if;

                if pwm_cnt < PWM_DUTY then
                    pwm_sig <= '1';
                else
                    pwm_sig <= '0';
                end if;
            end if;
        end if;
    end process;

    ena <= pwm_sig;
    enb <= pwm_sig;

    -- H-Bridge direction decoding (Fwd = 1,0; Rev = 0,1; Stop = 0,0)
    in1 <= '1' when (motor_en = '1' and motor_dir = '1') else '0';
    in2 <= '1' when (motor_en = '1' and motor_dir = '0') else '0';
    in3 <= '1' when (motor_en = '1' and motor_dir = '1') else '0';
    in4 <= '1' when (motor_en = '1' and motor_dir = '0') else '0';
end architecture behavioral;
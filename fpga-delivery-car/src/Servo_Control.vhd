library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity Servo_Control is
    Port (
        clk       : in  STD_LOGIC;
        reset     : in  STD_LOGIC;
        lid_open  : in  STD_LOGIC;
        servo_pwm : out STD_LOGIC
    );
end Servo_Control;

architecture Behavioral of Servo_Control is

    constant PERIOD_CYCLES : integer := 2000000;
    constant CLOSED_PULSE  : integer := 175000;
    constant OPEN_PULSE    : integer := 90000;

    signal counter     : integer range 0 to PERIOD_CYCLES - 1 := 0;
    signal pulse_width : integer range 0 to PERIOD_CYCLES - 1 := OPEN_PULSE;
    signal pwm_reg     : STD_LOGIC := '0';

begin

    process(clk)
    begin
        if rising_edge(clk) then
            if counter = PERIOD_CYCLES - 1 then
                counter <= 0;
                if reset = '1' or lid_open = '1' then
                    pulse_width <= OPEN_PULSE;
                else
                    pulse_width <= CLOSED_PULSE;
                end if;
            else
                counter <= counter + 1;
            end if;

            if counter < pulse_width then
                pwm_reg <= '1';
            else
                pwm_reg <= '0';
            end if;
        end if;
    end process;

    servo_pwm <= pwm_reg;

end Behavioral;
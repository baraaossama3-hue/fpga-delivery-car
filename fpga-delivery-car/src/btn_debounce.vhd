library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity btn_debounce is
    generic (
        DEBOUNCE_CYCLES : natural := 2_000_000  -- 20 ms @ 100 MHz
    );
    port (
        clk        : in  std_logic;
        rst        : in  std_logic;
        btn_in     : in  std_logic;
        pulse_out  : out std_logic
    );
end entity btn_debounce;

architecture behavioral of btn_debounce is
    signal sync_0, sync_1 : std_logic := '0';
    signal stable_state   : std_logic := '0';
    signal prev_state     : std_logic := '0';
    signal cnt            : natural range 0 to DEBOUNCE_CYCLES := 0;
begin
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                sync_0       <= '0';
                sync_1       <= '0';
                stable_state <= '0';
                prev_state   <= '0';
                cnt          <= 0;
                pulse_out    <= '0';
            else
                -- 2-FF input synchronizer
                sync_0 <= btn_in;
                sync_1 <= sync_0;

                if sync_1 /= stable_state then
                    if cnt < DEBOUNCE_CYCLES - 1 then
                        cnt <= cnt + 1;
                    else
                        stable_state <= sync_1;
                        cnt          <= 0;
                    end if;
                else
                    cnt <= 0;
                end if;

                -- Rising-edge single-cycle pulse
                prev_state <= stable_state;
                if stable_state = '1' and prev_state = '0' then
                    pulse_out <= '1';
                else
                    pulse_out <= '0';
                end if;
            end if;
        end if;
    end process;
end architecture behavioral;
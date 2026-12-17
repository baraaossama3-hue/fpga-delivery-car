library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity trig_scheduler is
    generic (
        SLOT_CYCLES  : natural := 2_000_000;  -- 20 ms @ 100 MHz
        TRIG_CYCLES  : natural := 1_000       -- 10 us  @ 100 MHz
    );
    port (
        clk       : in  std_logic;
        rst       : in  std_logic;
        trig_f    : out std_logic;   -- Front  (slot 0, t = 0 ms)
        trig_r    : out std_logic;   -- Rear   (slot 1, t = 20 ms)
        trig_b    : out std_logic    -- Box    (slot 2, t = 40 ms)
    );
end trig_scheduler;

architecture behavioral of trig_scheduler is
    signal slot_cnt : natural range 0 to SLOT_CYCLES - 1 := 0;
    signal slot     : natural range 0 to 2 := 0;
begin
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                slot_cnt <= 0;
                slot     <= 0;
                trig_f   <= '0';
                trig_r   <= '0';
                trig_b   <= '0';
            else
                -- slot timing
                if slot_cnt = SLOT_CYCLES - 1 then
                    slot_cnt <= 0;
                    if slot = 2 then slot <= 0; else slot <= slot + 1; end if;
                else
                    slot_cnt <= slot_cnt + 1;
                end if;

                -- one TRIG pulse at the start of each sensor's slot
                trig_f <= '0'; trig_r <= '0'; trig_b <= '0';
                if slot_cnt < TRIG_CYCLES then
                    case slot is
                        when 0      => trig_f <= '1';
                        when 1      => trig_r <= '1';
                        when others => trig_b <= '1';
                    end case;
                end if;
            end if;
        end if;
    end process;
end behavioral;
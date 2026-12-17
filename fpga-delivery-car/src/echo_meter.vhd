library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity echo_meter is
    generic (
        MIN_CNT   : natural := 0;      -- 0 cm (no lower limit)
        MAX_CNT   : natural := 174_000;      -- 30 cm (5800 cycles/cm * 30)
        CONFIRM_N : natural := 2;           -- consecutive readings needed
        WATCHDOG  : natural := 12_000_000   -- 120 ms without an echo = "miss" reading
    );
    port (
        clk      : in  std_logic;
        rst      : in  std_logic;
        enable   : in  std_logic;   -- state-specific role gate
        echo_in  : in  std_logic;   -- from voltage divider (asynchronous)
        detect   : out std_logic    -- '1' = confirmed detection within 0..30 cm
    );
end echo_meter;

architecture behavioral of echo_meter is
    signal echo_s1, echo_s2, echo_d : std_logic := '0';
    signal detect_r                 : std_logic := '0';
begin
    detect <= detect_r;

    process(clk)
        variable width     : natural range 0 to MAX_CNT + 1 := 0;
        variable measuring : boolean := false;
        variable hits      : natural range 0 to CONFIRM_N := 0;
        variable misses    : natural range 0 to CONFIRM_N := 0;
        variable wd        : natural range 0 to WATCHDOG := 0;
        variable evaluate  : boolean;
        variable in_range  : boolean;
    begin
        if rising_edge(clk) then
            -- 2-FF synchronizer + edge-detect register
            echo_s1 <= echo_in;
            echo_s2 <= echo_s1;
            echo_d  <= echo_s2;

            evaluate := false;
            in_range := false;

            if rst = '1' or enable = '0' then
                -- sensor not in its active state: clear everything
                width := 0; measuring := false;
                hits := 0;  misses := 0; wd := 0;
                detect_r <= '0';
            else
                -- pulse-width measurement
                if echo_s2 = '1' and echo_d = '0' then          -- rising edge
                    width := 1;
                    measuring := true;
                elsif echo_s2 = '1' and measuring then          -- ECHO high
                    if width <= MAX_CNT then
                        width := width + 1;                     -- saturates at MAX_CNT+1
                    end if;
                elsif echo_s2 = '0' and echo_d = '1' and measuring then  -- falling edge
                    evaluate  := true;
                    in_range  := (width >= MIN_CNT) and (width <= MAX_CNT);
                    measuring := false;
                end if;

                -- watchdog: no echo completed -> counts as an out-of-range reading
                if evaluate then
                    wd := 0;
                elsif wd = WATCHDOG - 1 then
                    wd := 0;
                    evaluate := true;
                    in_range := false;
                else
                    wd := wd + 1;
                end if;

                -- consecutive-reading confirmation filter
                if evaluate then
                    if in_range then
                        misses := 0;
                        if hits < CONFIRM_N then hits := hits + 1; end if;
                        if hits >= CONFIRM_N then detect_r <= '1'; end if;
                    else
                        hits := 0;
                        if misses < CONFIRM_N then misses := misses + 1; end if;
                        if misses >= CONFIRM_N then detect_r <= '0'; end if;
                    end if;
                end if;
            end if;
        end if;
    end process;
end behavioral;
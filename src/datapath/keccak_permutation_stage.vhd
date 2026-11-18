library work;
use work.keccak_globals.all;
use work.sha3_globals.all;

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;

entity keccak_permutation_stage is
    port(
        clk: in std_logic;
        rst_n: in std_logic;
        clock_en: in std_logic;
        clear: in std_logic;
        sha3_mode: in std_logic_vector(2 downto 0); -- 000 SHA3-224, 001 SHA3-256, 010 SHA3-384, 011 SHA3-512, 100 SHAKE128, 101 SHAKE256
        init_keccak_state: in std_logic; -- set zero_state before first absorb
        absorb_or_squeeze: in std_logic; -- 0 absorb, 1 squeeze
        trigger_permutation: in std_logic; -- requires different logic during absorb and squeeze stages! must come from control_unit!
        padded_message_block: in std_logic_vector(SHAKE128_bitrate-1 downto 0);
        all_buffer_data_sent: in std_logic;

        total_in_keccak_stage: out integer;
        total_out_keccak_stage: out integer;

        busy: out std_logic;
        permuted_state_valid: out std_logic; -- all 24 rounds are done!
        permuted_state: out std_logic_vector(SHA3_state_width-1 downto 0)
    );
end entity keccak_permutation_stage;

architecture rtl of keccak_permutation_stage is

constant zero_state: std_logic_vector(SHA3_state_width-1 downto 0) := (others=>'0');

signal d_keccak_state, q_keccak_state: std_logic_vector(SHA3_state_width-1 downto 0);
signal en_keccak_state_reg, internal_keccak_done, done_counter: std_logic;
signal round_number: unsigned(4 downto 0);
signal state_to_permute, permuted_state_internal, state_round0 : std_logic_vector(SHA3_state_width-1 downto 0);

signal busy_internal: std_logic;
signal VSX_sel: std_logic_vector(3 downto 0);
signal total_in, total_out  : integer := 0;

begin

total_in_keccak_stage <= total_in;
total_out_keccak_stage <= total_out;

en_keccak_state_reg <= (trigger_permutation and (not done_counter)) or init_keccak_state;

VSX_sel(2 downto 0) <= sha3_mode;
VSX_sel(3) <= absorb_or_squeeze;
g0: entity work.VSX
    port map(
        VSX_sel => VSX_sel,
        message_block => padded_message_block,
        state_feedback => q_keccak_state,
        state_to_permute => state_round0
    );

g1: entity work.nmux21
    generic map(N => SHA3_state_width)
    port map(
        a => state_round0,
        b => q_keccak_state,
        s => busy_internal,
        z => state_to_permute
    );

g2: entity work.nmux21
    generic map(N => SHA3_state_width)
    port map(
        a => permuted_state_internal,
        b => zero_state,
        s => init_keccak_state,
        z => d_keccak_state
    );

g3: entity work.reg
    generic map(N => SHA3_state_width)
    port map(
        clk => clk,
        rst_n => rst_n,
        clock_en => clock_en,
        clear => clear,
        en => en_keccak_state_reg,
        d => d_keccak_state,
        q => q_keccak_state
    );

round_counter: entity work.round_counter_subpipelined
    port map(
        clk => clk,
        rst_n => rst_n,
        clock_en => clock_en,
        clear => clear or (not trigger_permutation),
        sha3_mode => sha3_mode,
        en => trigger_permutation,
        round_number => round_number,
        done => done_counter
    );

g4: entity work.KeccakF1600_round_subpipelined
    port map(
        clk => clk,
        rst_n => rst_n,
        clock_en => clock_en,
        sha3_mode => sha3_mode,
        round_number => round_number,
        state_to_permute => state_to_permute,
        permuted_state => permuted_state_internal
    );


busy_flag: process(clk, rst_n)
begin
    if rst_n = '0' then
        busy_internal <= '0';
    elsif rising_edge(clk) then
        if clock_en = '1' then
            if clear = '1' then
                busy_internal <= '0';
            else
                if busy_internal = '1' then
                    busy_internal <= not done_counter;
                else
                    busy_internal <= trigger_permutation and (not done_counter);
                end if;
            end if;
        end if;
    end if;
end process;


busy <= busy_internal;
permuted_state_valid <= done_counter;
permuted_state <= q_keccak_state;

process(clk, rst_n)
begin
    if rst_n = '0' then
        total_in <= 0;
        total_out <= 0;
    elsif rising_edge(clk) then
        if clock_en = '1' then
            if clear = '1' then
                total_in <= 0;
                total_out <= 0;
            else
                if trigger_permutation = '1' and busy_internal='0' and absorb_or_squeeze='0' then
                    total_in <= total_in + 1;
                end if;
                if done_counter = '1' and busy_internal='1' then
                    total_out <= total_out + 1;
                end if;
            end if;
        end if;
    end if;
end process;

end architecture rtl;

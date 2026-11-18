library work;
use work.keccak_globals.all;
use work.sha3_globals.all;

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;

entity KeccakF1600_round_subpipelined is
    port(
        clk: in std_logic;
        rst_n: in std_logic;
        clock_en: in std_logic;
        sha3_mode: in std_logic_vector(2 downto 0);
        round_number: in unsigned(4 downto 0);
        state_to_permute: in std_logic_vector(SHA3_state_width-1 downto 0);
        permuted_state: out std_logic_vector(SHA3_state_width-1 downto 0)
    );
end entity KeccakF1600_round_subpipelined;

architecture rtl of KeccakF1600_round_subpipelined is

signal round_constant: std_logic_vector(63 downto 0);
signal array_of_bits_keccak_state_in  : k_state;
signal array_of_bits_keccak_state_out : k_state;

begin

g0: entity work.simplified_keccak_round_constants_gen
    port map(
        round_number => round_number,
        round_constant_signal_out => round_constant
    );

-- Convert state to array of bits representation S[1600] -> A[5][5][64]
g1: entity work.state_to_array
    port map(
        state => state_to_permute,
        array_of_bits => array_of_bits_keccak_state_in
    );

-- Perform Keccak-f permutation
g2: entity work.keccak_round_subpipelined
    port map(
        clk => clk,
        rst_n => rst_n,
        clock_en => clock_en,
        sha3_mode => sha3_mode,
        round_in => array_of_bits_keccak_state_in,
        round_constant_signal => round_constant,
        round_out => array_of_bits_keccak_state_out
    );

-- Convert array of bits representation to linear state A[5][5][64] -> S[1600]
g3: entity work.array_to_state
    port map(
        array_of_bits => array_of_bits_keccak_state_out,
        state => permuted_state
    );

end architecture rtl;
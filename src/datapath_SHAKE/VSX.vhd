library work;
use work.keccak_globals.all;
use work.sha3_globals.all;

library ieee;
use ieee.std_logic_1164.all;

-- XORing and mode selection
entity VSX is
    port(
        VSX_sel: in std_logic_vector(1 downto 0); -- bit 1: absorb(0) or squeeze(1) || bit 0: SHAKE128(0) or SHAKE256(1)
        message_block: in std_logic_vector(SHAKE128_bitrate-1 downto 0); -- we use biggest bitrate to fit both SHAKE128 and SHAKE256
        state_feedback: in std_logic_vector(SHA3_state_width-1 downto 0);
        state_to_permute: out std_logic_vector(SHA3_state_width-1 downto 0)
    );
end entity VSX;

architecture rtl of VSX is

signal XORed_message_block: std_logic_vector(SHAKE128_bitrate-1 downto 0);
signal SHAKE128_state_absorb, SHAKE256_state_absorb, state_absorb: std_logic_vector(SHA3_state_width-1 downto 0);

begin

g0: entity work.nxor
    generic map(N => SHAKE128_bitrate)
    port map(
        a => message_block,
        b => state_feedback(SHAKE128_bitrate-1 downto 0),
        z => XORed_message_block
    );

SHAKE128_state_absorb <= state_feedback(SHA3_state_width-1 downto SHA3_state_width-SHAKE128_capacity) & XORed_message_block(SHAKE128_bitrate-1 downto 0);
SHAKE256_state_absorb <= state_feedback(SHA3_state_width-1 downto SHA3_state_width-SHAKE256_capacity) & XORed_message_block(SHAKE256_bitrate-1 downto 0);

g1: entity work.nmux21
    generic map(N => SHA3_state_width)
    port map(
        a => SHAKE128_state_absorb,
        b => SHAKE256_state_absorb,
        s => VSX_sel(0),
        z => state_absorb
    );

g2: entity work.nmux21
    generic map(N => SHA3_state_width)
    port map(
        a => state_absorb,
        b => state_feedback,
        s => VSX_sel(1),
        z => state_to_permute
    );

end architecture;
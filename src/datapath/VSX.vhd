library work;
use work.keccak_globals.all;
use work.sha3_globals.all;

library ieee;
use ieee.std_logic_1164.all;

-- XORing and mode selection
entity VSX is
    port(
        VSX_sel: in std_logic_vector(3 downto 0); -- bit 3: absorb(0) or squeeze(1) || bits 2-0: SHA3-224(000), SHA3-256(001), SHA3-384(010), SHA3-512(011), SHAKE128(100), SHAKE256(101)
        message_block: in std_logic_vector(SHAKE128_bitrate-1 downto 0); -- we use biggest bitrate to fit both SHAKE128 and SHAKE256
        state_feedback: in std_logic_vector(SHA3_state_width-1 downto 0);
        state_to_permute: out std_logic_vector(SHA3_state_width-1 downto 0)
    );
end entity VSX;

architecture rtl of VSX is

signal XORed_message_block: std_logic_vector(SHAKE128_bitrate-1 downto 0);
signal SHA3_224_state_absorb, SHA3_256_state_absorb, SHA3_384_state_absorb,
    SHA3_512_state_absorb, SHAKE128_state_absorb, SHAKE256_state_absorb,
    state_absorb_hashes_224_or_256, state_absorb_hashes_384_or_512, state_absorb_hashes,
    state_absorb_shakes, state_absorb_final: std_logic_vector(SHA3_state_width-1 downto 0);

begin

g0: entity work.nxor
    generic map(N => SHAKE128_bitrate)
    port map(
        a => message_block,
        b => state_feedback(SHAKE128_bitrate-1 downto 0),
        z => XORed_message_block
    );
SHA3_224_state_absorb <= state_feedback(SHA3_state_width-1 downto SHA3_state_width-SHA3_224_capacity) & XORed_message_block(SHA3_224_bitrate-1 downto 0);
SHA3_256_state_absorb <= state_feedback(SHA3_state_width-1 downto SHA3_state_width-SHA3_256_capacity) & XORed_message_block(SHA3_256_bitrate-1 downto 0);
SHA3_384_state_absorb <= state_feedback(SHA3_state_width-1 downto SHA3_state_width-SHA3_384_capacity) & XORed_message_block(SHA3_384_bitrate-1 downto 0);
SHA3_512_state_absorb <= state_feedback(SHA3_state_width-1 downto SHA3_state_width-SHA3_512_capacity) & XORed_message_block(SHA3_512_bitrate-1 downto 0);
SHAKE128_state_absorb <= state_feedback(SHA3_state_width-1 downto SHA3_state_width-SHAKE128_capacity) & XORed_message_block(SHAKE128_bitrate-1 downto 0);
SHAKE256_state_absorb <= state_feedback(SHA3_state_width-1 downto SHA3_state_width-SHAKE256_capacity) & XORed_message_block(SHAKE256_bitrate-1 downto 0);

g1: entity work.nmux21
    generic map(N => SHA3_state_width)
    port map(
        a => SHA3_224_state_absorb,
        b => SHA3_256_state_absorb,
        s => VSX_sel(0),
        z => state_absorb_hashes_224_or_256
    );

g2: entity work.nmux21
    generic map(N => SHA3_state_width)
    port map(
        a => SHA3_384_state_absorb,
        b => SHA3_512_state_absorb,
        s => VSX_sel(0),
        z => state_absorb_hashes_384_or_512
    );
g3: entity work.nmux21
    generic map(N => SHA3_state_width)
    port map(
        a => state_absorb_hashes_224_or_256,
        b => state_absorb_hashes_384_or_512,
        s => VSX_sel(1),
        z => state_absorb_hashes
    );

g4: entity work.nmux21
    generic map(N => SHA3_state_width)
    port map(
        a => SHAKE128_state_absorb,
        b => SHAKE256_state_absorb,
        s => VSX_sel(0),
        z => state_absorb_shakes
    );

g5: entity work.nmux21
    generic map(N => SHA3_state_width)
    port map(
        a => state_absorb_hashes,
        b => state_absorb_shakes,
        s => VSX_sel(2),
        z => state_absorb_final
    );

g6: entity work.nmux21
    generic map(N => SHA3_state_width)
    port map(
        a => state_absorb_final,
        b => state_feedback,
        s => VSX_sel(3),
        z => state_to_permute
    );

end architecture;
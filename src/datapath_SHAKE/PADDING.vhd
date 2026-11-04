library work;
use work.keccak_globals.all;
use work.sha3_globals.all;

library ieee;
use ieee.std_logic_1164.all;

entity PADDING is
    port(
        sha3_mode: in std_logic;
        valid_message_block: in std_logic;
        message_block_length: in integer;
        unpadded_message_block: in std_logic_vector(SHAKE128_bitrate-1 downto 0);
        padded_message_block: out std_logic_vector(SHAKE128_bitrate-1 downto 0)
    );
end entity PADDING;

architecture rtl of PADDING is

type mux_selects is array (0 to SHAKE128_bitrate-1) of std_logic_vector(1 downto 0);
signal s: mux_selects;

signal needs_padding: std_logic;
signal safe_r_idx: integer;

begin

-- now that message is ok, check if we need padding
needs_padding <= '1' when ((sha3_mode='0' and message_block_length < SHAKE128_bitrate) or (sha3_mode='1' and message_block_length < SHAKE256_bitrate)) else '0';

GEN_MUXES: for i in 0 to SHAKE128_bitrate-1 generate

    -- s(i)(0) decides if use message_block or not
    s(i)(0) <= '0' when (i < message_block_length) else '1';
    -- s(i)(1) decides if we pad with '1' or '0' (apply only the final 1, because the first one is in the Ox1F constant)
    s(i)(1) <= '1' when (needs_padding = '1' and ((sha3_mode='0' and i=SHAKE128_bitrate-1) or (sha3_mode='1' and i=SHAKE256_bitrate-1))) else '0';

    mux_i: entity work.mux31 port map(
        a => unpadded_message_block(i),
        b => '0',
        c => '1',
        s => s(i),
        z => padded_message_block(i)
    );
end generate;

end architecture rtl;
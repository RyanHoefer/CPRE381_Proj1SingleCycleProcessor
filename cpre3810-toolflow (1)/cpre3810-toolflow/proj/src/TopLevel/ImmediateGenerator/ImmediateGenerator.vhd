library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity ImmediateGenerator is
    port (
        i_Instruction : in  std_logic_vector(31 downto 0);
        i_ImmType     : in  std_logic_vector(2 downto 0);
        o_Immediate   : out std_logic_vector(31 downto 0)
    );
end ImmediateGenerator;

architecture dataflow of ImmediateGenerator is
begin

    with i_ImmType select
        o_Immediate <=

            -- I-type: addi, lw, jalr, immediate ALU operations
            (31 downto 12 => i_Instruction(31)) &
            i_Instruction(31 downto 20)
            when "000",

            -- S-type: sw, sh, sb
            (31 downto 12 => i_Instruction(31)) &
            i_Instruction(31 downto 25) &
            i_Instruction(11 downto 7)
            when "001",

            -- U-type: lui, auipc
            i_Instruction(31 downto 12) &
            "000000000000"
            when "010",

            -- B-type: beq, bne, blt, bge, bltu, bgeu
            (31 downto 13 => i_Instruction(31)) &
            i_Instruction(31) &
            i_Instruction(7) &
            i_Instruction(30 downto 25) &
            i_Instruction(11 downto 8) &
            '0'
            when "011",

            -- J-type: jal
            (31 downto 21 => i_Instruction(31)) &
            i_Instruction(31) &
            i_Instruction(19 downto 12) &
            i_Instruction(20) &
            i_Instruction(30 downto 21) &
            '0'
            when "100",

            -- Unsupported immediate types
            (others => '0')
            when others;

end dataflow;

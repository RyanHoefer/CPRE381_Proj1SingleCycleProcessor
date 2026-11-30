library ieee;
use ieee.std_logic_1164.all;

entity HazardDetectionUnit is
  port (
    -- From Instruction in ID
    i_id_rs1                 : in std_logic_vector(4 downto 0);
    i_id_rs2                 : in std_logic_vector(4 downto 0);
    i_id_uses_rs1            : in std_logic;
    i_id_uses_rs2            : in std_logic;
    i_id_needs_operands_in_id : in std_logic;

    -- From Instruction in EX
    i_ex_rd                  : in std_logic_vector(4 downto 0);
    i_ex_reg_write           : in std_logic;
    i_ex_result_src          : in std_logic_vector(2 downto 0);

    -- From instruction in MEM
    i_mem_rd                 : in std_logic_vector(4 downto 0);
    i_mem_reg_write          : in std_logic;
    
    -- Should a stall happen this cycle?
    o_stall_id               : out std_logic
  );
end entity HazardDetectionUnit;

architecture dataflow of HazardDetectionUnit is
  signal s_loadUseStall, s_RAWStall, s_mem_match, s_ex_match : std_logic;

begin

    s_mem_match <= '1' when 
    (i_mem_reg_write = '1') and -- make sure instruction is writing to teh register file
    (i_mem_rd /= "00000") and -- disregard writes to x0
    (
        ((i_id_uses_rs1 = '1') and (i_mem_rd = i_id_rs1)) or -- make sure that the instruction  uses rs1 and that rd in mem is the same as rs1
        ((i_id_uses_rs2 = '1') and (i_mem_rd = i_id_rs2))  -- same thing but rs2
    ) else '0';  

    s_ex_match <= '1' when 
    (i_ex_reg_write = '1') and -- make sure that the instruction is writing to a register
    (i_ex_rd /= "00000") and -- disregard writes to x0

    (
        ((i_id_uses_rs1 = '1') and (i_ex_rd = i_id_rs1)) or -- make sure that the instruction  uses rs1 and that rd in ex is the same as rs1
        ((i_id_uses_rs2 = '1') and (i_ex_rd = i_id_rs2)) -- same thing but rs2
    ) else '0';  




    s_RAWStall <= '1' when 
    (i_id_needs_operands_in_id = '1') -- if the isntruction needs its values to be correct in id
      and ((s_ex_match or s_mem_match) = '1') else '0';


    s_loadUseStall <= '1' when 
    (((i_id_uses_rs1 = '1') and (i_ex_rd = i_id_rs1)) or -- make sure that the instruction uses rs1 and that rd in ex is the same as rs1
    ((i_id_uses_rs2 = '1') and (i_ex_rd = i_id_rs2)))
    and i_ex_result_src = "001" and -- make sure that the writeback mux is "001" to select the load from memory
    i_ex_reg_write = '1' and -- make sure that the instruction will write to registers
    i_ex_rd /= "00000" and -- make sure that rd isnt x0
    i_id_needs_operands_in_id = '0' -- the current instruction shouldnt consume rs1 or rs2 in ID
    else '0';




  o_stall_id <= s_RAWStall or s_loadUseStall;
end architecture dataflow;
library ieee;
use ieee.std_logic_1164.all;

entity ForwardingUnit is
  port (
    -- Consumer currently in EX (from ID/EX)
    i_ex_rs1        : in std_logic_vector(4 downto 0);
    i_ex_rs2        : in std_logic_vector(4 downto 0);
    i_ex_uses_rs1   : in std_logic;
    i_ex_uses_rs2   : in std_logic;

    -- Older producer currently in MEM (from EX/MEM)
    i_mem_rd         : in std_logic_vector(4 downto 0);
    i_mem_reg_write  : in std_logic;
    i_mem_result_src : in std_logic_vector(2 downto 0);

    -- Older producer currently in WB (from MEM/WB)
    i_wb_rd         : in std_logic_vector(4 downto 0);
    i_wb_reg_write  : in std_logic;

    -- "00" = saved ID/EX operand
    -- "10" = EX/MEM result
    -- "01" = MEM/WB writeData
    o_forward_a     : out std_logic_vector(1 downto 0); 
    o_forward_b     : out std_logic_vector(1 downto 0)  
  );
end entity ForwardingUnit;

architecture dataflow of ForwardingUnit is
  signal s_rs1_mem_wb_match, s_rs2_mem_wb_match, s_rs1_ex_mem_match, s_rs2_ex_mem_match, s_forward_rs1_from_ex_mem, s_forward_rs2_from_ex_mem  : STD_LOGIC;
begin
    s_rs1_mem_wb_match <= '1' when 
        (i_wb_reg_write = '1') and
        (i_wb_rd = i_ex_rs1) and 
        (i_wb_rd /= "00000") and 
        (i_ex_uses_rs1 = '1')
     else '0';
     
     s_rs2_mem_wb_match <= '1' when 
        (i_wb_reg_write = '1') and
        (i_wb_rd = i_ex_rs2) and 
        (i_wb_rd /= "00000") and 
        (i_ex_uses_rs2 = '1')
     else '0'; 

     s_rs1_ex_mem_match <= '1' when 
        (i_ex_uses_rs1 = '1') and 
        (i_mem_reg_write = '1') and 
        (i_mem_rd = i_ex_rs1) and 
        (i_mem_rd /= "00000")
     else '0';

     s_rs2_ex_mem_match <= '1' when 
        (i_ex_uses_rs2 = '1') and 
        (i_mem_reg_write = '1') and 
        (i_mem_rd = i_ex_rs2) and 
        (i_mem_rd /= "00000")
     else '0';

     s_forward_rs1_from_ex_mem <= '1' when
        (s_rs1_ex_mem_match = '1') and 
        (i_mem_result_src /= "001")
    else '0';

    s_forward_rs2_from_ex_mem <= '1' when
        (s_rs2_ex_mem_match = '1') and 
        (i_mem_result_src /= "001")
    else '0';

  o_forward_a <= "10" when s_forward_rs1_from_ex_mem = '1' 
                else "01" when ((s_rs1_mem_wb_match = '1') and(s_rs1_ex_mem_match = '0')) 
                else "00";
  o_forward_b <= "10" when s_forward_rs2_from_ex_mem = '1' 
                else "01" when ((s_rs2_mem_wb_match = '1') and(s_rs2_ex_mem_match = '0')) 
                else "00";
end architecture dataflow;
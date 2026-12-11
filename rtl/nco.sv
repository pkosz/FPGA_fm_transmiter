module nco_tb #(
    
    parameter int PHASE_WIDTH = 32
    
)(
    input logic clk,
    input logic rst,
    input logic[PHASE_WIDTH-1:0] tuning_word,
    input logic signed[PHASE_WIDTH-1:0] mod_offset,
    output logic rf_out,
    output logic[7:0] phase_top
);

logic [PHASE_WIDTH - 1: 0] phase_acc;
logic [PHASE_WIDTH - 1: 0] phase_nxt;

always_ff @(posedge clk)begin
    if(rst)begin
    
        phase_acc <= '0;
    
    
    end else begin
        
        phase_acc <= phase_nxt;

    end


    
end




always_comb begin

    phase_nxt = phase_acc + tuning_word + mod_offset;

    rf_out = phase_acc[PHASE_WIDTH-1];

    phase_top = phase_acc[PHASE_WIDTH-1 -:8];

end


endmodule
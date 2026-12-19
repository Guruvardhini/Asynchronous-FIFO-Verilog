// ============================================
// Synchronizer Module
// ============================================
module synchronizer #(
    parameter int WIDTH = 1,
    parameter int STAGES = 2
)(
    input  logic          clk,
    input  logic          rst_n,
    input  logic [WIDTH-1:0] async_in,
    output logic [WIDTH-1:0] sync_out
);
    
    logic [WIDTH-1:0] sync_reg [STAGES-1:0];
    
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (int i = 0; i < STAGES; i++) begin
                sync_reg[i] <= '0;
            end
            sync_out <= '0;
        end else begin
            sync_reg[0] <= async_in;
            for (int i = 1; i < STAGES; i++) begin
                sync_reg[i] <= sync_reg[i-1];
            end
            sync_out <= sync_reg[STAGES-1];
        end
    end
    
endmodule

// ============================================
// Gray Code Converter
// ============================================
module gray_code #(
    parameter int WIDTH = 4
)(
    input  logic [WIDTH-1:0] binary_in,
    output logic [WIDTH-1:0] gray_out
);
    
    assign gray_out = binary_in ^ (binary_in >> 1);
    
endmodule

// ============================================
// Gray to Binary Converter
// ============================================
module gray_to_binary #(
    parameter int WIDTH = 4
)(
    input  logic [WIDTH-1:0] gray_in,
    output logic [WIDTH-1:0] binary_out
);
    
    always_comb begin
        binary_out[WIDTH-1] = gray_in[WIDTH-1];
        for (int i = WIDTH-2; i >= 0; i--) begin
            binary_out[i] = binary_out[i+1] ^ gray_in[i];
        end
    end
    
endmodule

// ============================================
// Asynchronous FIFO Core
// ============================================
module async_fifo #(
    parameter int DATA_WIDTH = 8,
    parameter int FIFO_DEPTH = 16
)(
    // Write Interface
    input  logic                wr_clk,
    input  logic                wr_rst_n,
    input  logic                wr_en,
    input  logic [DATA_WIDTH-1:0] wr_data,
    output logic                full,
    
    // Read Interface
    input  logic                rd_clk,
    input  logic                rd_rst_n,
    input  logic                rd_en,
    output logic [DATA_WIDTH-1:0] rd_data,
    output logic                empty,
    
    // Optional Status Outputs
    output logic [31:0] fifo_count
);
    
    localparam PTR_WIDTH = $clog2(FIFO_DEPTH) + 1;
    
    // Internal signals
    logic [PTR_WIDTH-1:0] wr_ptr, rd_ptr;
    logic [PTR_WIDTH-1:0] wr_ptr_gray, rd_ptr_gray;
    logic [PTR_WIDTH-1:0] wr_ptr_sync, rd_ptr_sync;
    logic [PTR_WIDTH-1:0] wr_ptr_bin, rd_ptr_bin;
    
    // Dual-port memory
    logic [DATA_WIDTH-1:0] mem [0:FIFO_DEPTH-1];
    
    // Write pointer logic
    always_ff @(posedge wr_clk or negedge wr_rst_n) begin
        if (!wr_rst_n) begin
            wr_ptr <= '0;
        end else if (wr_en && !full) begin
            wr_ptr <= wr_ptr + 1;
        end
    end
    
    // Write to memory
    always_ff @(posedge wr_clk) begin
        if (wr_en && !full) begin
            mem[wr_ptr[PTR_WIDTH-2:0]] <= wr_data;
        end
    end
    
    // Read pointer logic
    always_ff @(posedge rd_clk or negedge rd_rst_n) begin
        if (!rd_rst_n) begin
            rd_ptr <= '0;
        end else if (rd_en && !empty) begin
            rd_ptr <= rd_ptr + 1;
        end
    end
    
    // Read from memory
    assign rd_data = mem[rd_ptr[PTR_WIDTH-2:0]];
    
    // Gray code conversion
    gray_code #(.WIDTH(PTR_WIDTH)) wr_gray_conv (
        .binary_in(wr_ptr),
        .gray_out(wr_ptr_gray)
    );
    
    gray_code #(.WIDTH(PTR_WIDTH)) rd_gray_conv (
        .binary_in(rd_ptr),
        .gray_out(rd_ptr_gray)
    );
    
    // Synchronizers
    synchronizer #(.WIDTH(PTR_WIDTH), .STAGES(2)) sync_wr_to_rd (
        .clk(rd_clk),
        .rst_n(rd_rst_n),
        .async_in(wr_ptr_gray),
        .sync_out(wr_ptr_sync)
    );
    
    synchronizer #(.WIDTH(PTR_WIDTH), .STAGES(2)) sync_rd_to_wr (
        .clk(wr_clk),
        .rst_n(wr_rst_n),
        .async_in(rd_ptr_gray),
        .sync_out(rd_ptr_sync)
    );
    
    // Gray to binary conversion for synchronized pointers
    gray_to_binary #(.WIDTH(PTR_WIDTH)) gray_to_bin_wr (
        .gray_in(rd_ptr_sync),
        .binary_out(rd_ptr_bin)
    );
    
    gray_to_binary #(.WIDTH(PTR_WIDTH)) gray_to_bin_rd (
        .gray_in(wr_ptr_sync),
        .binary_out(wr_ptr_bin)
    );
    
    // Full and empty generation
    assign full = (wr_ptr[PTR_WIDTH-2:0] == rd_ptr_bin[PTR_WIDTH-2:0]) &&
                  (wr_ptr[PTR_WIDTH-1] != rd_ptr_bin[PTR_WIDTH-1]);
    
    assign empty = (wr_ptr_bin == rd_ptr);
    
    // FIFO count calculation (in write domain)
    always_comb begin
        if (wr_ptr[PTR_WIDTH-1] == rd_ptr_bin[PTR_WIDTH-1]) begin
            fifo_count = wr_ptr[PTR_WIDTH-2:0] - rd_ptr_bin[PTR_WIDTH-2:0];
        end else begin
            fifo_count = FIFO_DEPTH + wr_ptr[PTR_WIDTH-2:0] - rd_ptr_bin[PTR_WIDTH-2:0];
        end
    end
    
endmodule
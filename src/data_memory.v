module data_memory #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 32,
    parameter MEM_DEPTH  = 256,
    parameter INIT_SORT  = 0
)(
    input  wire                  clk,
    input  wire                  rst,
    input  wire                  mem_read,
    input  wire                  mem_write,
    input  wire [ADDR_WIDTH-1:0] address,
    input  wire [DATA_WIDTH-1:0] write_data,
    output wire [DATA_WIDTH-1:0] read_data,
    // Portas auxiliares não-intrusivas para inspeção em tempo real na FPGA DE2-115
    input  wire [ADDR_WIDTH-1:0] dbg_mem_addr,
    output wire [DATA_WIDTH-1:0] dbg_mem_data,
    output wire [DATA_WIDTH-1:0] dbg_v0,
    output wire [DATA_WIDTH-1:0] dbg_v1,
    output wire [DATA_WIDTH-1:0] dbg_v2,
    output wire [DATA_WIDTH-1:0] dbg_v3,
    output wire [DATA_WIDTH-1:0] dbg_v4
);

    localparam INDEX_WIDTH = $clog2(MEM_DEPTH);

    reg [DATA_WIDTH-1:0] mem [0:MEM_DEPTH-1];
    integer i;

    initial begin
        for (i = 0; i < MEM_DEPTH; i = i + 1)
            mem[i] = {DATA_WIDTH{1'b0}};

        if (INIT_SORT != 0) begin
            // Vetor inicial desordenado v[0..4] = {5, 4, 3, 2, 1} e tamanho n = 5 (em mem[5], byte 20)
            mem[0] = {{(DATA_WIDTH-4){1'b0}}, 4'd5};
            mem[1] = {{(DATA_WIDTH-4){1'b0}}, 4'd4};
            mem[2] = {{(DATA_WIDTH-4){1'b0}}, 4'd3};
            mem[3] = {{(DATA_WIDTH-4){1'b0}}, 4'd2};
            mem[4] = {{(DATA_WIDTH-4){1'b0}}, 4'd1};
            mem[5] = {{(DATA_WIDTH-4){1'b0}}, 4'd5};
        end
    end

    // Leitura combinacional controlada por mem_read
    assign read_data    = (mem_read) ? mem[address[INDEX_WIDTH+1:2]] : {DATA_WIDTH{1'b0}};

    // Leituras diretas não-intrusivas para observação em hardware (FPGA) e testbenches
    assign dbg_mem_data = mem[dbg_mem_addr[INDEX_WIDTH+1:2]];
    assign dbg_v0       = mem[0];
    assign dbg_v1       = mem[1];
    assign dbg_v2       = mem[2];
    assign dbg_v3       = mem[3];
    assign dbg_v4       = mem[4];

    // Escrita síncrona na borda de subida do clock e restauração do vetor no reset assíncrono
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < MEM_DEPTH; i = i + 1) begin
                if (INIT_SORT != 0 && i == 0)
                    mem[i] <= {{(DATA_WIDTH-4){1'b0}}, 4'd5};
                else if (INIT_SORT != 0 && i == 1)
                    mem[i] <= {{(DATA_WIDTH-4){1'b0}}, 4'd4};
                else if (INIT_SORT != 0 && i == 2)
                    mem[i] <= {{(DATA_WIDTH-4){1'b0}}, 4'd3};
                else if (INIT_SORT != 0 && i == 3)
                    mem[i] <= {{(DATA_WIDTH-4){1'b0}}, 4'd2};
                else if (INIT_SORT != 0 && i == 4)
                    mem[i] <= {{(DATA_WIDTH-4){1'b0}}, 4'd1};
                else if (INIT_SORT != 0 && i == 5)
                    mem[i] <= {{(DATA_WIDTH-4){1'b0}}, 4'd5};
                else
                    mem[i] <= {DATA_WIDTH{1'b0}};
            end
        end else if (mem_write) begin
            mem[address[INDEX_WIDTH+1:2]] <= write_data;
        end
    end

endmodule

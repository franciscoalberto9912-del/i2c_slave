module slave(
    input  logic clk,
    input  logic scl,
    input  logic rst,
    inout  wire  sda
);

logic sda_1, sda_2, sda_3;
logic scl_1, scl_2, scl_3;

logic pos_scl;
logic neg_scl;

logic sda_oe;

logic [3:0] count_bit;

logic [7:0] data_dir;
logic [7:0] rx_data;
logic [7:0] tx_data;

logic start_detect;
logic stop_detect;

assign pos_scl =  scl_2 && ~scl_3;
assign neg_scl = ~scl_2 &&  scl_3;

assign start_detect = (sda_3 && !sda_2 && scl_2);
assign stop_detect  = (!sda_3 && sda_2 && scl_2);

localparam logic [6:0] dir    = 7'b0000011;
localparam logic [7:0] data_i = 8'b10101010;

typedef enum logic [3:0] {
    ESPERA,
    FRAME_DIR,
    ACK_1,
    RW,
    FRAME_OUT,
    ACK_OUT,
    FRAME_IN,
    ACK_IN,
    STOP
} state_t;

state_t state, next_state;

assign sda = (sda_oe) ? 1'b0 : 1'bz;

// sincronizadores
always_ff @(posedge clk or negedge rst) begin

    if(!rst) begin

        sda_1 <= 0;
        sda_2 <= 0;
        sda_3 <= 0;

        scl_1 <= 0;
        scl_2 <= 0;
        scl_3 <= 0;

    end
    else begin

        sda_1 <= sda;
        sda_2 <= sda_1;
        sda_3 <= sda_2;

        scl_1 <= scl;
        scl_2 <= scl_1;
        scl_3 <= scl_2;

    end

end

// registro de estado
always_ff @(posedge clk or negedge rst) begin

    if(!rst)
        state <= ESPERA;
    else
        state <= next_state;

end

// FSM
always_comb begin

    next_state = state;
    sda_oe     = 1'b0;

    case(state)

        ESPERA: begin

            if(start_detect)
                next_state = FRAME_DIR;

        end

        FRAME_DIR: begin

            if(count_bit == 4'd8)
                next_state = ACK_1;

        end

        ACK_1: begin

            if(dir == data_dir[7:1]) begin
                sda_oe     = 1'b1;
                next_state = RW;
            end
            else begin
                next_state = STOP;
            end

        end

        RW: begin

            if(data_dir[0])
                next_state = FRAME_OUT;
            else
                next_state = FRAME_IN;

        end

        FRAME_IN: begin

            if(count_bit == 4'd8)
                next_state = ACK_IN;

        end

        ACK_IN: begin

            sda_oe = 1'b1;
            next_state = STOP;

        end

        FRAME_OUT: begin

            if(tx_data[7] == 1'b0)
                sda_oe = 1'b1;
            else
                sda_oe = 1'b0;

            if(count_bit == 4'd8)
                next_state = ACK_OUT;

        end

        ACK_OUT: begin

            sda_oe = 1'b0;

            if(sda_2 == 1'b0)
                next_state = STOP;
            else
                next_state = STOP;

        end

        STOP: begin

            if(stop_detect)
                next_state = ESPERA;

        end

        default: begin

            next_state = ESPERA;

        end

    endcase

end

// contador de bits
always_ff @(posedge clk or negedge rst) begin

    if(!rst)

        count_bit <= 4'd0;

    else if(state != FRAME_DIR &&
            state != FRAME_OUT &&
            state != FRAME_IN)

        count_bit <= 4'd0;

    else if(pos_scl)

        count_bit <= count_bit + 1'b1;

end

// recibir dirección
always_ff @(posedge clk or negedge rst) begin

    if(!rst || state == STOP)

        data_dir <= 8'h00;

    else if(state == FRAME_DIR && pos_scl)

        data_dir <= {data_dir[6:0], sda_2};

end

// recibir datos del master
always_ff @(posedge clk or negedge rst) begin

    if(!rst)

        rx_data <= 8'h00;

    else if(state == FRAME_IN && pos_scl)

        rx_data <= {rx_data[6:0], sda_2};

end

// cargar y desplazar dato a transmitir
always_ff @(posedge clk or negedge rst) begin

    if(!rst)

        tx_data <= 8'h00;

    else begin

        if(state == RW && next_state == FRAME_OUT)

            tx_data <= data_i;

        else if(state == FRAME_OUT && neg_scl)

            tx_data <= {tx_data[6:0], 1'b0};

    end

end

endmodule

module DE1_SoC(CLOCK_50, CLOCK_500Hz, KEY_N, LEDR, HEX0_N, HEX1_N, HEX2_N, HEX3_N, HEX4_N, HEX5_N);
    input  wire        CLOCK_50;
    input  wire        CLOCK_500Hz;
    input  wire [3:0]  KEY_N;
    output wire [9:0]  LEDR;
    output wire [6:0]  HEX0_N;
    output wire [6:0]  HEX1_N;
    output wire [6:0]  HEX2_N;
    output wire [6:0]  HEX3_N;
    output wire [6:0]  HEX4_N;
    output wire [6:0]  HEX5_N;

    reg [3:0] por_cnt;
    reg       por_done;
    initial begin
        por_cnt  = 4'd0;
        por_done = 1'b0;
    end
    always @(posedge CLOCK_50) begin
        if(!por_done) begin
            if(por_cnt == 4'd15)
                por_done = 1'b1;
            else
                por_cnt <= por_cnt + 1'b1;
        end
    end

    reg  key_sync1, key_sync2, key_press_reg;
    wire key_press;
    always @(posedge CLOCK_50) begin
        key_sync1   <= KEY_N[0];
        key_sync2   <= key_sync1;
        key_press_reg <= key_sync2 & (!key_sync1);
    end
    assign key_press = key_press_reg;

    wire [9:0] q;
    wire       cout;
    wire       rst4017;
    assign rst4017 = (!por_done) | q[3];
    cd4017 u_4017(key_press_reg, rst4017, 1'b0, cout, q);

    wire st0, st1, st2;
    assign st0 = q[0];
    assign st1 = q[1];
    assign st2 = q[2];
    wire [1:0] state;
    assign state = st2 ? 2'd2 : (st1 ? 2'd1 : 2'd0);

    wire gen_clk;
    clk_gen_o u_gen(8'd50, 8'd200, gen_clk);

    wire a, b, c, d, e, f, g;
    cd4511 u_4511(state[0], state[1], 1'b0, 1'b0, a, b, c, d, e, f, g);

    assign HEX0_N = ~{a, b, c, d, e, f, g};
    assign HEX1_N = 7'b1111111;
    assign HEX2_N = 7'b1111111;
    assign HEX3_N = 7'b1111111;
    assign HEX4_N = 7'b1111111;
    assign HEX5_N = 7'b1111111;

    reg [7:0] c1, c2;
    reg       b1, b2;
    initial begin
        c1 = 8'd0;
        c2 = 8'd0;
        b1 = 1'b0;
        b2 = 1'b0;
    end
    always @(posedge CLOCK_500Hz) begin
        if(c1 == 8'd249) begin c1 <= 8'd0; b1 <= ~b1; end
        else c1 <= c1 + 1'b1;
        if(c2 == 8'd124) begin c2 <= 8'd0; b2 <= ~b2; end
        else c2 <= c2 + 1'b1;
    end

    wire led_on;
    assign led_on = st0 ? 1'b0 : (st1 ? b1 : b2);
    assign LEDR = {9'b000000000, led_on};

endmodule

function plant = three_tanks()
% three_tanks  Example of a custom system: three tanks in series.
%   States are the tank levels, the input is the flow into the first tank and
%   the output is the level of the last one. Copy this file to define your own
%   system. See make_plant for all the available fields.
    c_model = 0.30;   % outflow coefficient known to the controller
    c_actual = 0.33;  % true outflow coefficient

    plant = systems.make_plant(struct( ...
        'f_model', @(x, u, Ts) systems.integrate(@(x, u) tanks(x, u, c_model), x, u, Ts), ...
        'f_actual', @(x, u, Ts, d) systems.integrate(@(x, u) tanks(x, u, c_actual), x, u + d, Ts), ...
        'h', @(x) x(3), ...
        'x_op', [1; 1; 1], ...
        'u_op', c_model));
end

function dx = tanks(x, u, c)
    outflow = c * sqrt(max(x, 0));
    dx = [u; outflow(1:2)] - outflow;
end

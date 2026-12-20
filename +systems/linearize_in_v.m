function [A, B, C] = linearize_in_v(plant, x, v, Ts)
% linearize_in_v  Discrete linear model from v to y around (x, v).
%   Since u = v_to_u(x, v), holding v constant feeds the state back into u:
%   du = K*dx + g*dv, so A becomes A + B*K and B becomes B*g.
    [A, B, C] = systems.linearize(plant, x, plant.v_to_u(x, v), Ts);

    nx = plant.nx;
    K = zeros(1, nx);
    for i = 1:nx
        dx = zeros(nx, 1);
        dx(i) = 1e-5 * max(1, abs(x(i)));
        K(i) = (plant.v_to_u(x + dx, v) - plant.v_to_u(x - dx, v)) / (2 * dx(i));
    end
    dv = 1e-5 * max(1, abs(v));
    g = (plant.v_to_u(x, v + dv) - plant.v_to_u(x, v - dv)) / (2 * dv);

    A = A + B * K;
    B = B * g;
end

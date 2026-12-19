function [A, B, C] = linearize(plant, x, u, Ts)
% linearize  Discrete linear model of the plant model around (x, u).
%   Uses plant.jacobian for A and B if given, central differences otherwise.
    nx = plant.nx;
    A = zeros(nx);
    C = zeros(1, nx);
    numeric = isempty(plant.jacobian);

    for i = 1:nx
        dx = zeros(nx, 1);
        dx(i) = 1e-5 * max(1, abs(x(i)));
        C(i) = (plant.h(x + dx) - plant.h(x - dx)) / (2 * dx(i));
        if numeric
            A(:, i) = (plant.f_model(x + dx, u, Ts) - plant.f_model(x - dx, u, Ts)) / (2 * dx(i));
        end
    end

    if numeric
        du = 1e-5 * max(1, abs(u));
        B = (plant.f_model(x, u + du, Ts) - plant.f_model(x, u - du, Ts)) / (2 * du);
    else
        [A, B] = plant.jacobian(x, u, Ts);
    end
end

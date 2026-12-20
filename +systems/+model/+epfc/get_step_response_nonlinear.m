function step_response = get_step_response_nonlinear(plant, x0, v0, Ts, N_model)
% Response of the output to a unit step in v, with v (not u) held constant.
    dv = 1e-2;

    x = x0;
    y0 = zeros(N_model, 1);
    for i = 1:N_model
        x = plant.f_model(x, plant.v_to_u(x, v0), Ts);
        y0(i) = plant.h(x);
    end

    x = x0;
    y1 = zeros(N_model, 1);
    for i = 1:N_model
        x = plant.f_model(x, plant.v_to_u(x, v0 + dv), Ts);
        y1(i) = plant.h(x);
    end

    step_response = (y1 - y0) / dv;
end

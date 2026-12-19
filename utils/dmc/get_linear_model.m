function sys_d = get_linear_model(plant, Ts)
% get_linear_model  Discrete linear model whose step response DMC uses.
    if ~isempty(plant.linear_model)
        sys_d = plant.linear_model(Ts);
    else
        [A, B, C] = systems.linearize(plant, plant.x_op, plant.u_op, Ts);
        sys_d = ss(A, B, C, 0, Ts);
    end
end

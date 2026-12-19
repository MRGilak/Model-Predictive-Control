function plant = make_plant(def)
% make_plant  Validate a system definition and fill in the optional parts.
%   Single-input single-output systems with any number of states.
%
%   Required fields of def:
%     f_model(x, u, Ts)      -> next state, as known to the controller
%     x_op, u_op             operating point: state (nx-by-1) and input
%
%   Optional fields:
%     f_actual(x, u, Ts, d)  -> next state of the true system, d = disturbance
%                            (default: the model, with d added to the input)
%     h(x)                   -> scalar output                (default: x(1))
%     jacobian(x, u, Ts)     -> [A, B] of the discrete model (default: numeric)
%     linear_model(Ts)       -> discrete ss object used by DMC
%                            (default: f_model linearized at x_op, u_op)
%     u_to_v(x, u), v_to_u(x, v)
%                            change of input variable used by EPFC, of the form
%                            v = u + g(x). Give both or neither
%                            (default: v = u)
    known = {'f_model', 'x_op', 'u_op', 'f_actual', 'h', 'jacobian', ...
             'linear_model', 'u_to_v', 'v_to_u'};
    unknown = setdiff(fieldnames(def), known);
    if ~isempty(unknown)
        error('make_plant:unknownField', 'Unknown plant field(s): %s', strjoin(unknown, ', '));
    end
    for name = {'f_model', 'x_op', 'u_op'}
        if ~isfield(def, name{1})
            error('make_plant:missingField', 'Plant field "%s" is required.', name{1});
        end
    end
    if isfield(def, 'u_to_v') ~= isfield(def, 'v_to_u')
        error('make_plant:inputMapping', 'Define both u_to_v and v_to_u, or neither.');
    end

    f_model = def.f_model;
    plant = struct();
    plant.f_model = f_model;
    plant.f_actual = @(x, u, Ts, d) f_model(x, u + d, Ts);
    plant.h = @(x) x(1);
    plant.jacobian = [];
    plant.linear_model = [];
    plant.u_to_v = @(x, u) u;
    plant.v_to_u = @(x, v) v;

    names = fieldnames(def);
    for i = 1:numel(names)
        plant.(names{i}) = def.(names{i});
    end

    plant.x_op = plant.x_op(:);
    plant.nx = numel(plant.x_op);

    if ~isequal(size(f_model(plant.x_op, plant.u_op, 0.1)), [plant.nx, 1])
        error('make_plant:stateSize', 'f_model must return a %d-by-1 state, like x_op.', plant.nx);
    end
    if ~isscalar(plant.h(plant.x_op))
        error('make_plant:outputSize', 'h must return a scalar (single-output systems only).');
    end

    % EPFC applies the response to a change in u directly to changes in v
    v = plant.u_to_v(plant.x_op, plant.u_op);
    if abs(plant.u_to_v(plant.x_op, plant.u_op + 1) - v - 1) > 1e-8 || ...
            abs(plant.v_to_u(plant.x_op, v) - plant.u_op) > 1e-8
        error('make_plant:inputMapping', ...
            'The input mapping must have the form v = u + g(x), and v_to_u must invert u_to_v.');
    end
end

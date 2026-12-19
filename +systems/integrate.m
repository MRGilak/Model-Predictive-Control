function x = integrate(dxdt, x, u, Ts, substeps)
% integrate  Advance dx/dt = dxdt(x, u) by Ts, holding u constant.
%   Uses forward Euler with substeps (default 20).
    if nargin < 5
        substeps = 20;
    end
    for j = 1:substeps
        x = x + (Ts / substeps) * dxdt(x, u);
    end
end

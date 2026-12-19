# Model-Predictive-Control
This repository includes the MATLAB codes for a Dynamic Matrix Controller (DMC) and an Extended Predictive Functional Controller (EPFC). These two are basic types of Model-Predictive Control (MPC). The code can handle all sorts of model horizon, prediction horizon, control horizon, or gain tuning, along with mismatched model, control input limits, etc. 

Here is a very simple example of the reference tracking in presence of control input saturation:

<img width="800" height="300" alt="cart-with-spring" src="assets/images/main_output.png" />

## Documentation
Two dedicated README files are provided for DMC and EPFC, each with extensive algorithm introduction and implemenation details:
- [DMC document](/docs/DMC.md)
- [EPFC document](/docs/EPFC.md)

## Quick Start
To start using the controllers with your own system, define it in one file. Copy [three_tanks.m](/+systems/three_tanks.m), which describes a nonlinear system with three states, and change:
- `f_model(x, u, Ts)`: the next state according to your model, which is what the controllers use.
- `f_actual(x, u, Ts, d)`: the next state of the true system, with disturbance `d`. Leave it out if there is no model mismatch.
- `h(x)`: the output. The default is the first state.
- `x_op` and `u_op`: the operating point.

The optional fields are described in [make_plant.m](/+systems/make_plant.m). Then use your system in the custom system scripts for [DMC](/scripts/dmc/custom_system.m) and [EPFC](/scripts/epfc/custom_system.m), and tune the sampling time, horizons, weights and reference for it.

The system can have any number of states, but only one input and one output. DMC also needs it to be open-loop stable around the operating point, because it uses a finite step response. Only EPFC handles control input limits.

The other scripts, such as main for [DMC](/scripts/dmc/main.m) and [EPFC](/scripts/epfc/main.m), use a cart with a nonlinear spring.

_Note_: For EPFC, you have two options for linearizing your system:
- Using the Jacobian of your system (`jacobian`). It is computed numerically unless you provide the `jacobian` field.
- Using the perturbation method, which applies two step responses to the model and subtracts their responses to get a linearized model. In this case, you don't have to do anything. The logic is already defined [here](/+systems/+model/+epfc/get_step_response_nonlinear.m).

## Overall Architecture
There are three main folders:
- [+controllers](/+controllers/) is where the two controller classes are defined.
- [+systems](/+systems/) is where the system is defined. This is where you can define your own system, in one file such as [three_tanks.m](/+systems/three_tanks.m). The dynamics of the cart used by the other scripts are in two folders:
    - [+actual](/+systems/+actual/) is where the true system dynamics are defined.
    - [+model](/+systems/+model/) is where the model of the system is defined that will be used by the controllers.
- [scripts](/scripts/) is where all the scripts are saved. There are prewritten scripts for comparing almost all the tuning parameters. There are also general demo scripts that can be used for simple assessment of the controllers.

## Contribution
This repo is maintained by [me](https://github.com/MRGilak). Contributions are welcome as well.






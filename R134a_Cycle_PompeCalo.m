function [H, V, S, Tsat, Psat, hfg, h1, v1, p1, s1, h2, v2, p2, s2, h3, h4, COPflfr, COPflch] = R134a_Cycle_PompeCalo(Affiche, Tevap, Tcond, DTsurch, DTssref)
% R134a_Cycle_PompeCalo - Calculate thermodynamic properties for R134a
% and specific cycle points for a heat pump cycle
%
% Based on official Chemours/DuPont thermodynamic tables (NIST REFPROP)
% Reference state: hf = 200 kJ/kg, sf = 1 kJ/(kg·K) at 0°C
%
% Inputs (all optional with default values):
%   Affiche  - Affichage interne activé (bolléen)
%   Tevap    - Evaporation temperature (°C), default: -10
%   Tcond    - Condensation temperature (°C), default: 45
%   DTsurch  - Superheat (°C), default: 5
%   DTssref  - Subcooling (°C), default: 5
%
% Outputs:
%   H     - Enthalpy matrix (J/kg) [temperatures x superheat]
%   V     - Specific volume matrix (m^3/kg) [temperatures x superheat]
%   S     - Entropy matrix (kJ/(kg·K)) [temperatures x superheat]
%   Tsat  - Saturation temperature vector (°C) [column vector]
%   Psat  - Saturation pressure vector (Pa) [column vector]
%   hfg   - Enthalpy of vaporization vector (J/kg) [column vector]
%   
%   Cycle point 1 (superheated vapor after evaporator):
%   h1, v1, p1, s1 - Properties at T = Tevap + DTsurch, P = Psat(Tevap)
%                    h1 in J/kg, v1 in m³/kg, p1 in Pa, s1 in kJ/(kg·K)
%   
%   Cycle point 2 (superheated vapor after compression):
%   h2, v2, p2, s2 - Properties at s2 = s1 (isentropic), P = Psat(Tcond)
%                    h2 in J/kg, v2 in m³/kg, p2 in Pa, s2 in kJ/(kg·K)
%   
%   Cycle point 3 (subcooled liquid after condenser):
%   h3 - Enthalpy at T = Tcond - DTssref, P = Psat(Tcond) (J/kg)
%
%   Cycle point 4 (two-phase mixture after expansion):
%   h4 - Enthalpy after expansion valve (h4 = h3) (J/kg), P = Psat(Tevap)
%
%   Performance coefficients (dimensionless):
%   COPflfr - Coefficient of Performance for cooling (refrigeration)
%             COPflfr = (h1 - h4) / (h2 - h1)
%   COPflch - Coefficient of Performance for heating (heat pump)
%             COPflch = (h2 - h3) / (h2 - h1)

% Handle input arguments with default values
if nargin < 1 || isempty(Tevap)
    Affiche = false;
end
if nargin < 2 || isempty(Tevap)
    Tevap = -10; % °C
end
if nargin < 3 || isempty(Tcond)
    Tcond = 45; % °C
end
if nargin < 4 || isempty(DTsurch)
    DTsurch = 5; % °C
end
if nargin < 5 || isempty(DTssref)
    DTssref = 5; % °C
end

% Define saturation temperature range
Tsat = (-30:90)'; % Column vector from -30 to 90°C
n_temps = length(Tsat);
n_superheat = 6; % 0, 10, 20, 30, 40, 50°C superheat

% Preallocate output matrices
H = zeros(n_temps, n_superheat);
V = zeros(n_temps, n_superheat);
S = zeros(n_temps, n_superheat);
Psat = zeros(n_temps, 1);
hfg = zeros(n_temps, 1);

% Official ASHRAE saturation data from Chemours/DuPont tables
% Temperature [°C], Pressure [kPa], vg [m³/kg], hf [kJ/kg], hfg [kJ/kg], hg [kJ/kg], sf, sg
sat_table = [
    -40, 51.14, 0.3614, 148.4, 225.9, 374.3, 0.7967, 1.7655;
    -35, 66.07, 0.2843, 154.6, 222.8, 377.4, 0.8231, 1.7586;
    -30, 84.29, 0.2260, 160.9, 219.6, 380.6, 0.8492, 1.7525;
    -25, 106.32, 0.1817, 167.3, 216.4, 383.7, 0.8750, 1.7470;
    -20, 132.67, 0.1474, 173.7, 213.1, 386.8, 0.9005, 1.7422;
    -15, 163.90, 0.1207, 180.2, 209.7, 389.8, 0.9257, 1.7379;
    -10, 200.60, 0.0996, 186.7, 206.2, 392.9, 0.9507, 1.7341;
    -5, 243.39, 0.0828, 193.3, 202.5, 395.9, 0.9755, 1.7308;
    0, 292.93, 0.0693, 200.0, 198.8, 398.8, 1.0000, 1.7278;
    5, 349.87, 0.0583, 206.8, 194.9, 401.7, 1.0244, 1.7252;
    10, 414.92, 0.0494, 213.6, 190.9, 404.5, 1.0485, 1.7229;
    15, 488.78, 0.0421, 220.5, 186.8, 407.3, 1.0726, 1.7208;
    20, 572.25, 0.0360, 227.5, 182.5, 410.0, 1.0964, 1.7189;
    25, 666.06, 0.0309, 234.6, 178.0, 412.6, 1.1202, 1.7171;
    30, 771.02, 0.0266, 241.8, 173.3, 415.1, 1.1439, 1.7155;
    35, 887.91, 0.0230, 249.2, 168.3, 417.5, 1.1676, 1.7138;
    40, 1017.61, 0.0200, 256.6, 163.2, 419.8, 1.1912, 1.7122;
    45, 1161.01, 0.0174, 264.2, 157.7, 421.9, 1.2148, 1.7105;
    50, 1319.00, 0.0151, 271.9, 151.9, 423.8, 1.2384, 1.7086;
    55, 1492.59, 0.0132, 279.8, 145.8, 425.6, 1.2622, 1.7064;
    60, 1682.76, 0.0115, 287.9, 139.2, 427.1, 1.2861, 1.7039;
    65, 1890.54, 0.0100, 296.2, 132.1, 428.3, 1.3102, 1.7009;
    70, 2117.34, 0.0087, 304.8, 124.4, 429.1, 1.3347, 1.6971;
    75, 2364.31, 0.0075, 313.7, 115.8, 429.5, 1.3597, 1.6924;
    80, 2632.97, 0.0065, 322.9, 106.3, 429.2, 1.3854, 1.6863;
    85, 2925.11, 0.0055, 332.8, 95.3, 428.1, 1.4121, 1.6782;
    90, 3242.87, 0.0046, 343.4, 82.1, 425.5, 1.4406, 1.6668;
];

% Extract lookup arrays (internal calculations in kPa and kJ/kg)
T_lookup = sat_table(:, 1);
P_lookup_kPa = sat_table(:, 2);
vg_lookup = sat_table(:, 3);
hf_lookup_kJ = sat_table(:, 4);
hfg_lookup_kJ = sat_table(:, 5);
hg_lookup_kJ = sat_table(:, 6);
sf_lookup = sat_table(:, 7);
sg_lookup = sat_table(:, 8);

% Interpolate saturation properties for all temperatures
for i = 1:n_temps
    T_sat_C = Tsat(i);

    % Interpolate pressure (convert kPa to Pa)
    P_kPa = interp1(T_lookup, P_lookup_kPa, T_sat_C, 'pchip', 'extrap');
    Psat(i) = P_kPa * 1000; % Convert kPa to Pa

    % Interpolate phase change enthalpy (convert kJ/kg to J/kg)
    hfg_kJ = interp1(T_lookup, hfg_lookup_kJ, T_sat_C, 'pchip', 'extrap');
    hfg(i) = hfg_kJ * 1000; % Convert kJ/kg to J/kg

    % Interpolate saturated vapor properties (in kJ/kg for internal calc)
    h_sat_kJ = interp1(T_lookup, hg_lookup_kJ, T_sat_C, 'pchip', 'extrap');
    s_sat = interp1(T_lookup, sg_lookup, T_sat_C, 'pchip', 'extrap');
    vg_sat = interp1(T_lookup, vg_lookup, T_sat_C, 'pchip', 'extrap');

    % For each superheat level
    for j = 1:n_superheat
        superheat = (j-1) * 10; % 0, 10, 20, 30, 40, 50°C
        T_actual = T_sat_C + superheat;
        T_actual_K = T_actual + 273.15;
        T_sat_K = T_sat_C + 273.15;

        if j == 1
            % Saturated vapor (superheat = 0)
            H(i,j) = h_sat_kJ * 1000; % Convert kJ/kg to J/kg
            S(i,j) = s_sat;
            V(i,j) = vg_sat;
        else
            % Superheated vapor
            % Average specific heat for R134a in superheated region
            Cp_avg = 0.85 + 0.0015*T_actual + 0.0000005*T_actual^2;

            % Enthalpy: h = h_sat + Cp·ΔT (convert to J/kg)
            h_superheat_kJ = h_sat_kJ + Cp_avg * superheat;
            H(i,j) = h_superheat_kJ * 1000; % Convert kJ/kg to J/kg

            % Entropy: s = s_sat + Cp·ln(T/T_sat)
            S(i,j) = s_sat + Cp_avg * log(T_actual_K/T_sat_K);

            % Specific volume: ideal gas law with compressibility
            R = 0.0815; % Gas constant for R134a (kJ/kg·K)
            Tc = 374.23; % Critical temperature (K)
            Pc = 4060.3; % Critical pressure (kPa)

            % Compressibility factor
            Tr = T_actual_K / Tc;
            Pr = P_kPa / Pc;
            Z = 1.0 - 0.15*Pr + 0.10*Pr^2 - 0.05*Pr*Tr;

            % Volume
            V(i,j) = Z * R * T_actual_K / P_kPa;
        end
    end
end

%% Calculate cycle points

% Point 1: Superheated vapor at evaporator outlet
T1 = Tevap + DTsurch; % °C
p1_kPa = interp1(T_lookup, P_lookup_kPa, Tevap, 'pchip'); % kPa
p1 = p1_kPa * 1000; % Convert to Pa
h1_kJ = calculate_h_superheat(Tevap, DTsurch, T_lookup, hg_lookup_kJ);
h1 = h1_kJ * 1000; % Convert kJ/kg to J/kg
s1 = calculate_s_superheat(Tevap, DTsurch, T_lookup, sg_lookup);
v1 = calculate_v_superheat(T1, p1_kPa);

% Point 2: Superheated vapor at compressor outlet (isentropic compression)
p2_kPa = interp1(T_lookup, P_lookup_kPa, Tcond, 'pchip'); % kPa
p2 = p2_kPa * 1000; % Convert to Pa
% Find T2 such that s(T2, p2) = s1
T2_sat = Tcond; % Saturation temperature at p2
s2_sat = interp1(T_lookup, sg_lookup, T2_sat, 'pchip');

if s1 <= s2_sat
    % Should not happen in normal heat pump operation
    T2 = T2_sat;
    superheat2 = 0;
else
    % Iterate to find superheat that gives s2 = s1
    superheat2 = find_superheat_for_entropy(T2_sat, s1, T_lookup, sg_lookup);
    T2 = T2_sat + superheat2;
end

h2_kJ = calculate_h_superheat(T2_sat, superheat2, T_lookup, hg_lookup_kJ);
h2 = h2_kJ * 1000; % Convert kJ/kg to J/kg
s2 = s1; % Isentropic process
v2 = calculate_v_superheat(T2, p2_kPa);

% Point 3: Subcooled liquid at condenser outlet
T3 = Tcond - DTssref; % °C
p3 = p2; % Same pressure as point 2 (Pa)
% For subcooled liquid, approximate h ≈ hf at T3
hf_at_T3_kJ = interp1(T_lookup, hf_lookup_kJ, T3, 'pchip');
% Add subcooling correction (small effect)
Cp_liquid = 1.43; % kJ/(kg·K) for liquid R134a
h3_kJ = hf_at_T3_kJ - Cp_liquid * DTssref;
h3 = h3_kJ * 1000; % Convert kJ/kg to J/kg

% Point 4: Two-phase mixture after expansion valve
% h4 = h3 (isenthalpic expansion)
h4 = h3; % J/kg
p4 = p1; % Pressure drops to evaporator pressure (Pa)

%% Calculate COPs

% Work input by compressor (per unit mass)
W_comp = h2 - h1; % J/kg

% Cooling effect (refrigeration, heat absorbed at evaporator)
Q_evap = h1 - h4; % J/kg

% Heating effect (heat pump, heat rejected at condenser)
Q_cond = h2 - h3; % J/kg

% COP for refrigeration (cooling mode)
COPflfr = Q_evap / W_comp;

% COP for heat pump (heating mode)
COPflch = Q_cond / W_comp;

% Display cycle information
if Affiche
    fprintf('\n=== R134a Heat Pump Cycle Calculation ===\n');
    fprintf('\nCycle parameters:\n');
    fprintf('  Tevap = %.1f°C, Tcond = %.1f°C\n', Tevap, Tcond);
    fprintf('  Superheat = %.1f°C, Subcooling = %.1f°C\n', DTsurch, DTssref);
    fprintf('\nCycle points:\n');
    fprintf('  Point 1 (Evaporator outlet - superheated vapor):\n');
    fprintf('    T1 = %.2f°C, P1 = %.2f Pa (%.2f kPa)\n', T1, p1, p1/1000);
    fprintf('    h1 = %.2f J/kg (%.2f kJ/kg), s1 = %.4f kJ/(kg·K), v1 = %.5f m³/kg\n', h1, h1/1000, s1, v1);
    fprintf('\n  Point 2 (Compressor outlet - superheated vapor):\n');
    fprintf('    T2 = %.2f°C, P2 = %.2f Pa (%.2f kPa)\n', T2, p2, p2/1000);
    fprintf('    h2 = %.2f J/kg (%.2f kJ/kg), s2 = %.4f kJ/(kg·K), v2 = %.5f m³/kg\n', h2, h2/1000, s2, v2);
    fprintf('\n  Point 3 (Condenser outlet - subcooled liquid):\n');
    fprintf('    T3 = %.2f°C, P3 = %.2f Pa (%.2f kPa)\n', T3, p3, p3/1000);
    fprintf('    h3 = %.2f J/kg (%.2f kJ/kg)\n', h3, h3/1000);
    fprintf('\n  Point 4 (Expansion valve outlet - two-phase):\n');
    fprintf('    h4 = %.2f J/kg (%.2f kJ/kg), P4 = %.2f Pa (%.2f kPa)\n', h4, h4/1000, p4, p4/1000);
    fprintf('\nPerformance:\n');
    fprintf('  Compressor work:      W = %.2f J/kg (%.2f kJ/kg)\n', W_comp, W_comp/1000);
    fprintf('  Cooling capacity:  Q_evap = %.2f J/kg (%.2f kJ/kg)\n', Q_evap, Q_evap/1000);
    fprintf('  Heating capacity:  Q_cond = %.2f J/kg (%.2f kJ/kg)\n', Q_cond, Q_cond/1000);
    fprintf('  COP (refrigeration): COPflfr = %.3f\n', COPflfr);
    fprintf('  COP (heat pump):     COPflch = %.3f\n', COPflch);
end

end

%% Helper functions

function h = calculate_h_superheat(Tsat, superheat, T_lookup, hg_lookup)
    % Calculate enthalpy for superheated vapor (returns kJ/kg)
    h_sat = interp1(T_lookup, hg_lookup, Tsat, 'pchip');
    if superheat == 0
        h = h_sat;
    else
        T_actual = Tsat + superheat;
        Cp_avg = 0.85 + 0.0015*T_actual + 0.0000005*T_actual^2;
        h = h_sat + Cp_avg * superheat;
    end
end

function s = calculate_s_superheat(Tsat, superheat, T_lookup, sg_lookup)
    % Calculate entropy for superheated vapor
    s_sat = interp1(T_lookup, sg_lookup, Tsat, 'pchip');
    if superheat == 0
        s = s_sat;
    else
        T_actual = Tsat + superheat;
        T_actual_K = T_actual + 273.15;
        T_sat_K = Tsat + 273.15;
        Cp_avg = 0.85 + 0.0015*T_actual + 0.0000005*T_actual^2;
        s = s_sat + Cp_avg * log(T_actual_K/T_sat_K);
    end
end

function v = calculate_v_superheat(T, P_kPa)
    % Calculate specific volume for superheated vapor
    R = 0.0815; % kJ/(kg·K)
    Tc = 374.23; % K
    Pc = 4060.3; % kPa
    T_K = T + 273.15;

    Tr = T_K / Tc;
    Pr = P_kPa / Pc;
    Z = 1.0 - 0.15*Pr + 0.10*Pr^2 - 0.05*Pr*Tr;

    v = Z * R * T_K / P_kPa;
end

function superheat = find_superheat_for_entropy(Tsat, s_target, T_lookup, sg_lookup)
    % Find superheat needed to achieve target entropy
    % Using simple iteration
    superheat = 0;
    s_calc = calculate_s_superheat(Tsat, superheat, T_lookup, sg_lookup);

    if s_calc >= s_target
        return;
    end

    % Iterate to find superheat
    for sh = 0:0.5:100
        s_calc = calculate_s_superheat(Tsat, sh, T_lookup, sg_lookup);
        if s_calc >= s_target
            superheat = sh;
            return;
        end
    end
    superheat = 100; % Maximum
end

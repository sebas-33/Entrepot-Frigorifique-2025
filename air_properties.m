function props = air_properties(affichage, T_celsius)
%
%
% AIR_PROPERTIES Calcule les propriétés thermophysiques de l'air
%
% props = AIR_PROPERTIES(affichage, T_celsius) calcule les propriétés de l'air 
% à pression atmosphérique (1 atm) en fonction de la température en degrés Celsius.
%
% ENTRÉES:
%   affichage : Variable booléenne (true/false ou 1/0) pour activer/désactiver
%               l'affichage des résultats dans la console
%               - true ou 1  : Affiche les résultats
%               - false ou 0 : Pas d'affichage (mode silencieux)
%               VALEUR PAR DÉFAUT: false
%   T_celsius : Température en degrés Celsius [°C] (plage valide: 0 à 500°C)
%               VALEUR PAR DÉFAUT: 25°C
%
% SORTIE:
%   props : Structure contenant les propriétés suivantes (unités SI):
%       .Ro    : Masse volumique [kg/m³]
%       .Lbda  : Conductivité thermique [W/(m·K)]
%       .Cp    : Capacité calorifique massique [J/(kg·K)]
%       .Mu    : Viscosité dynamique [Pa·s] ou [kg/(m·s)]
%       .Nu    : Viscosité cinématique [m²/s]
%       .alpha : Coefficient de dilatation thermique [1/K]
%
% CORRÉLATIONS UTILISÉES:
%   - Masse volumique: Loi des gaz parfaits
%   - Viscosité dynamique: Formule de Sutherland
%   - Conductivité thermique: Polynôme cubique ajusté aux données expérimentales
%   - Capacité calorifique: Polynôme basé sur les tables thermodynamiques
%
% RÉFÉRENCES:
%   [1] Engineering Toolbox - Air Properties Tables
%       https://www.engineeringtoolbox.com/air-properties-d_1509.html
%   [2] Bouteloup, P. - Thermal Conductivity of Air vs. Temperature
%       Polynôme: k = 1.5207E-11*T³ - 4.8574E-08*T² + 1.0184E-04*T - 3.9333E-04
%   [3] Touloukian, Y.S. et al., Thermophysical Properties of Matter,
%       Vol. 11: Viscosity, IFI/Plenum, 1970
%   [4] NIST - Thermal Conductivity of Fluid Air
%
% EXEMPLES:
%   % Utilisation avec valeurs par défaut (false, 25°C)
%   props = air_properties();
%
%   % Spécifier uniquement l'affichage, température par défaut (25°C)
%   props = air_properties(true);
%
%   % Spécifier les deux paramètres
%   props = air_properties(true, 100);
%
%   % Mode silencieux à 200°C
%   props = air_properties(false, 200);
%
% Auteur: Fonction basée sur les tables thermodynamiques standards
% Date: Novembre 2025

    % Gestion des valeurs par défaut avec nargin
    if nargin < 1
        affichage = false;  % Valeur par défaut: pas d'affichage
    end
    
    if nargin < 2
        T_celsius = 25;     % Valeur par défaut: 25°C (température ambiante)
    end
    
    % Vérification du paramètre d'affichage
    if ~islogical(affichage) && ~isnumeric(affichage)
        error('Le premier paramètre doit être un booléen (true/false) ou numérique (1/0)');
    end
    
    % Conversion en booléen si nécessaire
    affichage = logical(affichage);
    
    % Vérification de la plage de température valide
    if T_celsius < 0 || T_celsius > 500
        error('La température doit être comprise entre 0°C et 500°C');
    end
    
    % Conversion en Kelvin
    T = T_celsius + 273.15;
    
    % Constantes physiques
    R = 287.05;           % Constante spécifique de l'air [J/(kg·K)]
    P_atm = 101325;       % Pression atmosphérique [Pa]
    
    %% 1. MASSE VOLUMIQUE (Ro) [kg/m³]
    % Calculée à partir de la loi des gaz parfaits: P = ρ·R·T
    props.Ro = P_atm / (R * T);
    
    %% 2. VISCOSITÉ DYNAMIQUE (Mu) [Pa·s]
    % Formule de Sutherland pour l'air
    % μ = μ₀ · (T/T₀)^(3/2) · (T₀ + S)/(T + S)
    % où S est la constante de Sutherland pour l'air
    T0 = 273.15;          % Température de référence [K]
    mu0 = 1.716e-5;       % Viscosité de référence à T0 [Pa·s]
    S = 110.4;            % Constante de Sutherland pour l'air [K]
    
    props.Mu = mu0 * (T/T0)^1.5 * (T0 + S)/(T + S);
    
    %% 3. CAPACITÉ CALORIFIQUE MASSIQUE (Cp) [J/(kg·K)]
    % Polynôme d'ajustement basé sur les données expérimentales
    % Valide pour l'air à pression atmosphérique entre 0 et 500°C
    % Source: Tables thermodynamiques standard
    a_cp = [1.9327e-10, -7.9999e-7, 1.1407e-3, -4.4890e-1, 1.0575e3];
    props.Cp = polyval(a_cp, T);
    
    %% 4. CONDUCTIVITÉ THERMIQUE (Lbda) [W/(m·K)]
    % Polynôme cubique ajusté aux données expérimentales (R² = 0.99993)
    % k = 1.5207E-11*T³ - 4.8574E-08*T² + 1.0184E-04*T - 3.9333E-04
    % Source: Bouteloup, P. et Engineering Toolbox
    % Vérifié: k(293.15K = 20°C) ≈ 0.0259 W/(m·K)
    props.Lbda = 1.5207e-11*T^3 - 4.8574e-8*T^2 + 1.0184e-4*T - 3.9333e-4;
    
    %% 5. VISCOSITÉ CINÉMATIQUE (Nu) [m²/s]
    % Calculée comme le rapport: ν = μ/ρ
    props.Nu = props.Mu / props.Ro;
    
    %% 6. COEFFICIENT DE DILATATION THERMIQUE (alpha) [1/K]
    % Pour un gaz parfait: α = 1/T
    props.alpha = 1 / T;
    
    %% AFFICHAGE CONDITIONNEL DES RÉSULTATS
    % L'affichage ne se fait que si le paramètre 'affichage' est true
    if affichage
        fprintf('\n=== PROPRIÉTÉS DE L''AIR À %.1f°C (%.2f K) ===\n', T_celsius, T);
        fprintf('Masse volumique (Ro)    : %.4f kg/m³\n', props.Ro);
        fprintf('Conductivité thermique  : %.5f W/(m·K)\n', props.Lbda);
        fprintf('Capacité calorifique    : %.2f J/(kg·K)\n', props.Cp);
        fprintf('Viscosité dynamique (Mu): %.4e Pa·s\n', props.Mu);
        fprintf('Viscosité cinématique   : %.4e m²/s\n', props.Nu);
        fprintf('Coeff. dilatation (α)   : %.4e K⁻¹\n', props.alpha);
        fprintf('=============================================\n\n');
    end
    
end

function props = moist_air_properties(affichage, T_celsius, HR_percent)
% MOIST_AIR_PROPERTIES Calcule les propriétés de l'air humide
%
% props = MOIST_AIR_PROPERTIES(affichage, T_celsius, HR_percent) calcule les 
% propriétés psychrométriques de l'air humide à pression atmosphérique (1 atm).
%
% ENTRÉES:
%   affichage  : Variable booléenne (true/false ou 1/0) pour activer/désactiver
%                l'affichage des résultats dans la console
%                - true ou 1  : Affiche les résultats
%                - false ou 0 : Pas d'affichage (mode silencieux)
%                VALEUR PAR DÉFAUT: false
%   T_celsius  : Température de bulbe sec en degrés Celsius [°C]
%                (plage valide: -20 à 100°C)
%                VALEUR PAR DÉFAUT: 20°C
%   HR_percent : Humidité relative [%] (plage valide: 0 à 100%)
%                VALEUR PAR DÉFAUT: 50%
%
% SORTIE:
%   props : Structure contenant les propriétés suivantes (unités SI):
%       .T        : Température de bulbe sec [°C]
%       .HR       : Humidité relative [%]
%       .Psat     : Pression de saturation de la vapeur d'eau [Pa]
%       .Pv       : Pression partielle de la vapeur d'eau [Pa]
%       .W        : Teneur en eau (base sèche) [kg_eau/kg_air_sec]
%       .x        : Teneur en eau [g_eau/kg_air_sec]
%       .rho_v    : Masse volumique de la vapeur d'eau [kg/m³]
%       .Tdew     : Température de rosée [°C]
%
% CORRÉLATIONS UTILISÉES:
%   - Pression de saturation: Formule d'August-Roche-Magnus (ou Tetens)
%   - Teneur en eau: Formule psychrométrique standard
%   - Température de rosée: Inversion de la formule de Magnus
%
% RÉFÉRENCES:
%   [1] Alduchov, O.A. and Eskridge, R.E. (1996). Improved Magnus form
%       approximation of saturation vapor pressure. J. Appl. Meteor., 35, 601-609
%   [2] Engineering Toolbox - Moist Air - Water Vapor and Saturation Pressure
%       https://www.engineeringtoolbox.com/water-vapor-saturation-pressure-air-d_689.html
%   [3] ASHRAE Handbook - Fundamentals (Chapter 1: Psychrometrics)
%   [4] DIMCLIM - Diagrammes psychrométriques (notation w pour humidité absolue)
%
% FORMULES CLÉS:
%   Pression de saturation (Magnus):
%       Psat = 611 × exp(17.625×T/(T+243.04))  [Pa]
%
%   Pression partielle de vapeur:
%       Pv = (HR/100) × Psat  [Pa]
%
%   Teneur en eau (base sèche) - notée W, w, r ou x selon les sources:
%       W = 0.622 × Pv/(P_atm - Pv)  [kg_eau/kg_air_sec]
%
%   où P_atm = 101325 Pa (pression atmosphérique)
%   et 0.622 = M_eau/M_air (ratio des masses molaires)
%
% EXEMPLES:
%   % Utilisation avec valeurs par défaut (false, 20°C, 50%)
%   props = moist_air_properties();
%
%   % Air à 25°C et 60% HR avec affichage
%   props = moist_air_properties(true, 25, 60);
%
%   % Air saturé (100% HR) à 30°C
%   props = moist_air_properties(true, 30, 100);
%
%   % Calcul de la masse d'eau dans une pièce
%   V_piece = 50;  % m³
%   T = 20;        % °C
%   HR = 60;       % %
%   props = moist_air_properties(false, T, HR);
%   rho_air_sec = 1.2;  % kg/m³ (approximation à 20°C)
%   masse_air_sec = rho_air_sec * V_piece;
%   masse_eau = props.W * masse_air_sec;
%   fprintf('Masse d''eau dans la pièce: %.2f kg\n', masse_eau);
%
% Auteur: Fonction basée sur les formulations psychrométriques standard
% Date: Novembre 2025

    % Gestion des valeurs par défaut avec nargin
    if nargin < 1
        affichage = false;   % Valeur par défaut: pas d'affichage
    end
    
    if nargin < 2
        T_celsius = 20;      % Valeur par défaut: 20°C (température ambiante)
    end
    
    if nargin < 3
        HR_percent = 50;     % Valeur par défaut: 50% d'humidité relative
    end
    
    % Vérification du paramètre d'affichage
    if ~islogical(affichage) && ~isnumeric(affichage)
        error('Le premier paramètre doit être un booléen (true/false) ou numérique (1/0)');
    end
    
    % Conversion en booléen si nécessaire
    affichage = logical(affichage);
    
    % Vérification de la plage de température valide
    if T_celsius < -20 || T_celsius > 100
        error('La température doit être comprise entre -20°C et 100°C');
    end
    
    % Vérification de l'humidité relative
    if HR_percent < 0 || HR_percent > 100
        error('L''humidité relative doit être comprise entre 0% et 100%');
    end
    
    % Stockage des paramètres d'entrée
    props.T = T_celsius;
    props.HR = HR_percent;
    
    % Conversion en Kelvin
    T_K = T_celsius + 273.15;
    
    % Constantes physiques
    P_atm = 101325;          % Pression atmosphérique standard [Pa]
    M_ratio = 0.622;         % Ratio masses molaires: M_eau/M_air = 18.015/28.966
    
    %% 1. PRESSION DE SATURATION DE LA VAPEUR D'EAU (Psat) [Pa]
    % Formule d'August-Roche-Magnus (aussi appelée formule de Tetens)
    % C'est la formule standard recommandée par l'OMM (Organisation Météorologique Mondiale)
    % et ASHRAE pour la plage de température -20°C à 50°C
    %
    % Psat = 611 × exp(17.625×T/(T+243.04))  [Pa]
    %
    % Coefficients selon Alduchov & Eskridge (1996):
    %   - Pour l'eau liquide (T > 0°C): a = 17.625, b = 243.04
    %   - Pour la glace (T < 0°C):      a = 22.587, b = 273.86
    %
    % Source: Alduchov and Eskridge (1996), eq. 21
    
    if T_celsius >= 0
        % Formule pour l'eau liquide (Magnus)
        a = 17.625;
        b = 243.04;
    else
        % Formule pour la glace (Magnus-Tetens sur glace)
        a = 22.587;
        b = 273.86;
    end
    
    props.Psat = 611 * exp(a * T_celsius / (T_celsius + b));
    
    %% 2. PRESSION PARTIELLE DE LA VAPEUR D'EAU (Pv) [Pa]
    % La pression partielle de la vapeur d'eau est proportionnelle
    % à l'humidité relative:
    %
    % Pv = (HR/100) × Psat
    %
    % - À 100% HR (saturation): Pv = Psat
    % - À 0% HR (air sec):      Pv = 0
    
    props.Pv = (HR_percent / 100) * props.Psat;
    
    %% 3. TENEUR EN EAU (BASE SÈCHE) - W [kg_eau/kg_air_sec]
    % La teneur en eau (humidity ratio ou mixing ratio) est le rapport
    % entre la masse de vapeur d'eau et la masse d'air sec.
    %
    % Notation: W (ou w, r, x selon les sources en psychrométrie)
    % - W : notation courante dans la littérature anglophone (ASHRAE)
    % - w : notation courante dans la littérature francophone
    % - r : notation utilisée dans les diagrammes DIMCLIM
    % - x : notation alternative utilisée dans certaines tables
    %
    % Formule psychrométrique standard (loi de Dalton + gaz parfait):
    % W = 0.622 × Pv/(P_atm - Pv)
    %
    % où:
    %   - 0.622 = M_eau/M_air (ratio des masses molaires)
    %   - M_eau = 18.015 g/mol (masse molaire de l'eau)
    %   - M_air = 28.966 g/mol (masse molaire moyenne de l'air)
    %
    % Cette formule est valable tant que Pv << P_atm (ce qui est presque
    % toujours le cas pour l'air atmosphérique)
    %
    % Source: ASHRAE Handbook - Fundamentals
    
    props.W = M_ratio * props.Pv / (P_atm - props.Pv);
    
    %% 4. TENEUR EN EAU EN g/kg [g_eau/kg_air_sec]
    % Conversion de la teneur en eau en grammes par kilogramme
    % pour faciliter la lecture (unité plus courante en pratique)
    
    props.x = props.W * 1000;  % Conversion kg/kg → g/kg
    
    %% 5. MASSE VOLUMIQUE DE LA VAPEUR D'EAU (rho_v) [kg/m³]
    % Calculée à partir de la loi des gaz parfaits pour la vapeur d'eau:
    %
    % ρ_v = Pv / (R_v × T)
    %
    % où R_v = 461.5 J/(kg·K) est la constante spécifique de la vapeur d'eau
    %
    % Source: Engineering Toolbox
    
    R_v = 461.5;  % Constante spécifique de la vapeur d'eau [J/(kg·K)]
    props.rho_v = props.Pv / (R_v * T_K);
    
    %% 6. TEMPÉRATURE DE ROSÉE (Tdew) [°C]
    % La température de rosée est la température à laquelle l'air doit être
    % refroidi (à pression constante) pour atteindre la saturation (100% HR).
    %
    % C'est la température à laquelle Psat(Tdew) = Pv
    %
    % Inversion de la formule de Magnus:
    % Tdew = b × ln(Pv/611) / (a - ln(Pv/611))
    %
    % Source: Inversion de la formule d'Alduchov & Eskridge (1996)
    
    if props.Pv > 0
        ln_ratio = log(props.Pv / 611);
        props.Tdew = b * ln_ratio / (a - ln_ratio);
    else
        props.Tdew = -273.15;  % Air parfaitement sec (cas théorique)
    end
    
    %% AFFICHAGE CONDITIONNEL DES RÉSULTATS
    % L'affichage ne se fait que si le paramètre 'affichage' est true
    if affichage
        fprintf('\n=== PROPRIÉTÉS DE L''AIR HUMIDE ===\n');
        fprintf('Température de bulbe sec    : %.1f°C\n', props.T);
        fprintf('Humidité relative (HR)      : %.1f%%\n', props.HR);
        fprintf('\n--- PRESSIONS ---\n');
        fprintf('Pression de saturation      : %.0f Pa (%.2f kPa)\n', props.Psat, props.Psat/1000);
        fprintf('Pression partielle vapeur   : %.0f Pa (%.2f kPa)\n', props.Pv, props.Pv/1000);
        fprintf('\n--- TENEUR EN EAU ---\n');
        fprintf('Teneur en eau W (base sèche): %.6f kg_eau/kg_air_sec\n', props.W);
        fprintf('                              %.2f g_eau/kg_air_sec\n', props.x);
        fprintf('\n--- AUTRES PROPRIÉTÉS ---\n');
        fprintf('Masse volumique vapeur      : %.6f kg/m³\n', props.rho_v);
        fprintf('Température de rosée        : %.1f°C\n', props.Tdew);
        fprintf('==========================================\n\n');
    end
    
end

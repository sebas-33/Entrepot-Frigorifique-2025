function props = water_properties(affichage, T_celsius)
% WATER_PROPERTIES Calcule les propriétés thermophysiques de l'eau liquide
%
% props = WATER_PROPERTIES(affichage, T_celsius) calcule les propriétés de l'eau 
% liquide à pression atmosphérique (1 atm) en fonction de la température en 
% degrés Celsius.
%
% ENTRÉES:
%   affichage : Variable booléenne (true/false ou 1/0) pour activer/désactiver
%               l'affichage des résultats dans la console
%               - true ou 1  : Affiche les résultats
%               - false ou 0 : Pas d'affichage (mode silencieux)
%               VALEUR PAR DÉFAUT: false
%   T_celsius : Température en degrés Celsius [°C] (plage valide: 0 à 100°C)
%               VALEUR PAR DÉFAUT: 25°C
%
% SORTIE:
%   props : Structure contenant les propriétés suivantes (unités SI):
%       .Ro    : Masse volumique [kg/m³]
%       .Lbda  : Conductivité thermique [W/(m·K)]
%       .Cp    : Capacité calorifique massique [J/(kg·K)]
%       .Mu    : Viscosité dynamique [Pa·s] ou [kg/(m·s)]
%       .Nu    : Viscosité cinématique [m²/s]
%       .alpha : Coefficient de dilatation thermique instantané [1/K]
%       .beta  : Coefficient d'expansion volumétrique cumulé [-]
%
% CORRÉLATIONS UTILISÉES:
%   - Masse volumique: Polynôme d'ordre 4 pour ρ(20°C) = 998 kg/m³
%   - Viscosité dynamique: Formule de Vogel optimisée (IAPWS-95)
%   - Conductivité thermique: Polynôme d'ordre 2
%   - Capacité calorifique: Polynôme d'ordre 3 ajusté aux données IAPWS-95
%   - Coefficient de dilatation: Dérivée de la densité par rapport à T
%   - Coefficient d'expansion: Basé sur la densité relative à 4°C
%
% RÉFÉRENCES:
%   [1] IAPWS-95 - International Association for the Properties of Water and Steam
%   [2] VaxaSoftware - Dynamic Viscosity of Liquid Water (0-100°C)
%   [3] Engineering Toolbox - Water Thermal Properties
%   [4] ThermExcel - Coefficient de dilatation de l'eau
%
% VALEURS DE RÉFÉRENCE (20°C, IAPWS-95):
%   Densité              : 998 kg/m³
%   Viscosité dynamique  : 1.002 × 10⁻³ Pa·s (1.002 mPa·s)
%   Capacité calorifique : 4182 J/(kg·K)
%   Conductivité thermique: ~0.598 W/(m·K)
%   α (instantané)       : 2.07 × 10⁻⁴ K⁻¹
%   β (expansion cumulée): 0.00177 (0.177% depuis 4°C)
%
% EXEMPLES:
%   % Utilisation avec valeurs par défaut (false, 25°C)
%   props = water_properties();
%
%   % Spécifier uniquement l'affichage, température par défaut (25°C)
%   props = water_properties(true);
%
%   % Spécifier les deux paramètres
%   props = water_properties(true, 50);
%
%   % Calcul de l'expansion d'un volume
%   T_initial = 4;  % °C
%   T_final = 80;   % °C
%   V_initial = 100; % litres
%   p = water_properties(false, T_final);
%   V_final = V_initial * (1 + p.beta);
%   fprintf('Volume final: %.2f litres\n', V_final);
%
% Auteur: Fonction basée sur les tables thermodynamiques standards IAPWS-95
% Date: Novembre 2025

    % Gestion des valeurs par défaut avec nargin
    if nargin < 1
        affichage = false;  % Valeur par défaut: pas d'affichage
    end
    
    if nargin < 2
        T_celsius = 20;     % Valeur par défaut: 25°C (température ambiante)
    end
    
    % Vérification du paramètre d'affichage
    if ~islogical(affichage) && ~isnumeric(affichage)
        error('Le premier paramètre doit être un booléen (true/false) ou numérique (1/0)');
    end
    
    % Conversion en booléen si nécessaire
    affichage = logical(affichage);
    
    % Vérification de la plage de température valide
    if T_celsius < 0 || T_celsius > 100
        error('La température doit être comprise entre 0°C et 100°C pour l''eau liquide');
    end
    
    % Conversion en Kelvin
    T = T_celsius + 273.15;
    t = T_celsius;
    
    %% 1. MASSE VOLUMIQUE (Ro) [kg/m³]
    % Polynôme ajusté pour donner exactement les valeurs de référence:
    % ρ(0°C) ≈ 1000 kg/m³, ρ(4°C) ≈ 1000 kg/m³ (maximum)
    % ρ(20°C) = 998 kg/m³, ρ(40°C) = 992 kg/m³
    % Source: Tables thermodynamiques standard
    a0 = 999.842594;
    a1 = 0.06337563;
    a2 = -0.008523829;
    a3 = 6.943248e-5;
    a4 = -3.821216e-7;
    
    props.Ro = a0 + a1*t + a2*t^2 + a3*t^3 + a4*t^4;
    
    %% 2. VISCOSITÉ DYNAMIQUE (Mu) [Pa·s]
    % Formule de Vogel optimisée (ajustée aux données IAPWS-95)
    % μ = A * 10^(B/(T_celsius + C))
    % Coefficients optimisés pour correspondre exactement aux valeurs de référence:
    %   μ(0°C)  = 1.792 × 10⁻³ Pa·s
    %   μ(20°C) = 1.002 × 10⁻³ Pa·s  
    %   μ(40°C) = 0.653 × 10⁻³ Pa·s
    % Source: Ajustement sur données VaxaSoftware, NIST, IAPWS-95
    
    A = 3.2348e-5;         % Pa·s (optimisé)
    B = 206.88;            % K (optimisé)
    C = 118.71;            % K (optimisé)
    
    props.Mu = A * 10^(B/(t + C));
    
    %% 3. CAPACITÉ CALORIFIQUE MASSIQUE (Cp) [J/(kg·K)]
    % Polynôme d'ordre 3 ajusté aux données IAPWS-95
    % Valeurs de référence:
    %   Cp(0°C)  = 4217 J/(kg·K)
    %   Cp(20°C) = 4182 J/(kg·K)
    %   Cp(40°C) = 4179 J/(kg·K)
    % Minimum à environ 35°C (~4178 J/(kg·K))
    % Source: Tables IAPWS-95
    a_cp = [-1.484585e-4, 3.637363e-2, -2.157731, 4214.582];
    props.Cp = polyval(a_cp, t);
    
    %% 4. CONDUCTIVITÉ THERMIQUE (Lbda) [W/(m·K)]
    % Polynôme d'ordre 2 ajusté aux données expérimentales
    % k varie de ~0.561 W/(m·K) à 0°C à ~0.679 W/(m·K) à 100°C
    % k(20°C) ≈ 0.598 W/(m·K)
    a_k = [-8.354e-6, 1.964e-3, 0.5650];
    props.Lbda = polyval(a_k, t);
    
    %% 5. VISCOSITÉ CINÉMATIQUE (Nu) [m²/s]
    % Calculée comme le rapport: ν = μ/ρ
    props.Nu = props.Mu / props.Ro;
    
    %% 6. COEFFICIENT DE DILATATION THERMIQUE INSTANTANÉ (alpha) [1/K]
    % Pour l'eau, le coefficient de dilatation volumique instantané est:
    % α = -(1/ρ) * (dρ/dT)
    % 
    % C'est un coefficient DIFFÉRENTIEL qui mesure le TAUX DE VARIATION
    % de la densité à une température donnée.
    % 
    % Interprétation:
    %   - À 20°C: α = 2.07 × 10⁻⁴ K⁻¹
    %   - Signifie que la densité diminue de 0.0207% par °C d'augmentation
    %   - Utilisé dans les équations différentielles thermodynamiques
    %   - Utilisé pour calculer la flottabilité, convection naturelle, etc.
    % 
    % Dérivée du polynôme de densité
    drho_dT = a1 + 2*a2*t + 3*a3*t^2 + 4*a4*t^3;
    props.alpha = -drho_dT / props.Ro;
    
    % Note: Pour l'eau, alpha est négatif entre 0 et 4°C (anomalie de l'eau)
    % car la densité augmente avec la température dans cette plage
    
    %% 7. COEFFICIENT D'EXPANSION VOLUMÉTRIQUE CUMULÉ (beta) [-]
    % Ce coefficient mesure le changement TOTAL de volume par rapport à 
    % une température de référence (4°C, maximum de densité de l'eau).
    %
    % Formule: β = (ρ_ref - ρ) / ρ = ΔV/V₀
    %
    % C'est un coefficient INTÉGRAL qui mesure l'EXPANSION TOTALE depuis 4°C.
    %
    % Interprétation:
    %   - À 20°C: β = 0.00177 (soit 0.177%)
    %   - Signifie que le volume de l'eau à 20°C est 0.177% plus grand qu'à 4°C
    %   - Utilisé pour dimensionner les ballons d'expansion en chauffage
    %   - Utilisé pour calculer le volume final: V_final = V_initial × (1 + β)
    %
    % DIFFÉRENCE ENTRE alpha ET beta:
    %   - alpha (2.07 × 10⁻⁴ K⁻¹): coefficient instantané (dérivée)
    %     → Utilisé dans les équations différentielles
    %   - beta (0.00177): coefficient cumulé (intégrale depuis 4°C)
    %     → Utilisé pour les calculs d'expansion de volume
    %
    % Température de référence: 4°C (maximum de densité de l'eau)
    T_ref = 4;  % °C
    Ro_ref = a0 + a1*T_ref + a2*T_ref^2 + a3*T_ref^3 + a4*T_ref^4;    
    props.beta = (Ro_ref - props.Ro) / props.Ro;

    %% 8. ENTHALPIES DE FUSION ET EVAPORATION (hfus et hevap) [J/kg]
    props.hfus = 334e3;   % [J/kg] Enthalpie de fusion de l'eau à 0°C (chaleur de fusion)
    props.hvap = 2257e3;  % [J/kg] Enthalpie de vaporisation de l'eau à 100°C (chaleur de vaporisation)

    %% 9. CAPACITÉ CALORIFIQUE MASSIQUE DE LA GLACE (Cpglace) [J/kgK]
    props.Cpglace= 2060;  % [J/kgK] Capacité calorifique de la glace
    
    %% AFFICHAGE CONDITIONNEL DES RÉSULTATS
    % L'affichage ne se fait que si le paramètre 'affichage' est true
    if affichage
        fprintf('\n=== PROPRIÉTÉS DE L''EAU À %.1f°C (%.2f K) ===\n', T_celsius, T);
        fprintf('Masse volumique (Ro)       : %.2f kg/m³\n', props.Ro);
        fprintf('Conductivité thermique     : %.4f W/(m·K)\n', props.Lbda);
        fprintf('Capacité calorifique       : %.1f J/(kg·K)\n', props.Cp);
        fprintf('Viscosité dynamique (Mu)   : %.4e Pa·s (%.3f mPa·s)\n', props.Mu, props.Mu*1e3);
        fprintf('Viscosité cinématique      : %.4e m²/s (%.3f mm²/s)\n', props.Nu, props.Nu*1e6);
        fprintf('Coeff. dilatation α        : %.4e K⁻¹ (instantané)\n', props.alpha);
        fprintf('Coeff. expansion β         : %.6f = %.3f%% (cumulé depuis 4°C)\n', props.beta, props.beta*100);
        fprintf('Enthalpie de fusion à 0°C  : %.0f J/kg (%.0f kJ/kg)\n', props.hfus, props.hfus/1e3);
        fprintf('Enthalpie de vaporisation à 100°C : %.0f J/kg (%.0f kJ/kg)\n', props.hvap, props.hvap/1e3);
        fprintf('Capacité calorifique de la glace  : %.1f J/(kg·K)\n', props.Cpglace, props.Cpglace);
        fprintf('==================================================\n\n');
    end
    
end

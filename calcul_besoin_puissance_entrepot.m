function [Pref1_kW, dt1_min, Pref2_kW, dt2_min] = calcul_besoin_puissance_entrepot(Affichage, Laent, Loent, Hauent, lstTyp, Tatm, Hratm, np, nh, Taentcons, DTfluc, dt2, Hrent, Tevapo, qualite_entrepot)
% CALCUL_BESOIN_PUISSANCE_ENTREPOT Calcule les besoins en puissance thermique
% d'un entrepôt frigorifique en tenant compte de tous les apports calorifiques
%
% Cette fonction calcule la puissance frigorifique nécessaire pour maintenir
% un entrepôt à sa température de consigne en compensant les apports thermiques
% provenant des parois, du renouvellement d'air, de l'éclairage, des personnes
% et de la respiration des produits stockés.
%
% Syntaxe:
%   [Pref1_kW, dt1_min, Pref2_kW, dt2_min] = calcul_besoin_puissance_entrepot(...)
%
% Entrées:
%   Affichage  - Booléen pour activer/désactiver l'affichage (défaut: false)
%                true (1)  : affiche tous les calculs détaillés
%                false (0) : mode silencieux, pas d'affichage
%   Laent      - Largeur de l'entrepôt [m] (défaut: 20)
%   Loent      - Longueur de l'entrepôt [m] (défaut: 50)
%   Hauent     - Hauteur de l'entrepôt [m] (défaut: 5)
%   lstTyp     - Liste des produits stockés {type1, masse1, type2, masse2, ...}
%                Exemple: {'pomme', 100000, 'poire', 100000} [kg]
%                (défaut: {'pomme', 100000, 'poire', 100000})
%   Tatm       - Température atmosphérique extérieure [°C] (défaut: 35)
%   Hratm      - Humidité relative atmosphérique [%] (défaut: 60)
%   np         - Nombre de personnes travaillant dans l'entrepôt (défaut: 5)
%   nh         - Nombre d'heures de présence par jour [h/j] (défaut: 8)
%   Taentcons  - Température de consigne dans l'entrepôt [°C] (défaut: 1)
%   DTfluc     - Écart de température accepté [°C] (défaut: 2)
%   dt2        - Temps requis pour revenir à Taentcons [min] (défaut: 5)
%   Hrent      - Humidité relative dans l'entrepôt [%] (défaut: 95)
%   Tevapo     - Température de surface des ailettes de l'évaporateur [°C]
%                (défaut: Taentcons - 12)
%   qualite_entrepot - Indice de qualité de l'entrepôt (chaîne de caractères)
%                Options: 'economique', 'standard', 'haute_performance', 'industriel'
%                (défaut: 'industriel' - meilleure qualité)
%                Impact sur: isolation, étanchéité, renouvellement d'air
%
% Sorties:
%   Pref1_kW   - Puissance frigorifique pour apports moyens journaliers [kW]
%   dt1_min    - Temps pour compenser apports d'air avec Pref1 [min]
%   Pref2_kW   - Puissance frigorifique pour refroidir en dt2 [kW]
%   dt2_min    - Temps requis (retour du paramètre d'entrée) [min]
%
% Exemples:
%   % Mode silencieux (défaut) - qualité industrielle
%   [P1, t1, P2, t2] = calcul_besoin_puissance_entrepot();
%   fprintf('Puissance frigorifique moyenne: %.2f kW\n', P1);
%
%   % Avec affichage détaillé - qualité industrielle
%   [P1, t1, P2, t2] = calcul_besoin_puissance_entrepot(true);
%
%   % Entrepôt économique
%   [P1, t1, P2, t2] = calcul_besoin_puissance_entrepot(true, 20, 50, 5, ...
%       {'pomme', 100000}, 35, 60, 5, 8, 1, 2, 5, 95, [], 'economique');
%
%   % Entrepôt haute performance avec tous les paramètres
%   [P1, t1, P2, t2] = calcul_besoin_puissance_entrepot(true, 25, 60, 6, ...
%       {'pomme', 150000}, 35, 60, 8, 10, 2, 1.5, 4, 92, -14, 'haute_performance');
%
% Auteur: Basé sur normes frigorifiques et bilans thermiques
% Date: Novembre 2025

    %% GESTION DES PARAMÈTRES PAR DÉFAUT
    if nargin < 1 || isempty(Affichage)
        Affichage = false; % booléen
    end
    if nargin < 2 || isempty(Laent)
        Laent = 20; % m
    end
    if nargin < 3 || isempty(Loent)
        Loent = 50; % m
    end
    if nargin < 4 || isempty(Hauent)
        Hauent = 5; % m
    end
    if nargin < 5 || isempty(lstTyp)
        lstTyp = {'pomme', 100000, 'poire', 100000};
    end
    if nargin < 6 || isempty(Tatm)
        Tatm = 35; % °C
    end
    if nargin < 7 || isempty(Hratm)
        Hratm = 60; % %
    end
    if nargin < 8 || isempty(np)
        np = 5; % personnes
    end
    if nargin < 9 || isempty(nh)
        nh = 8; % h/j
    end
    if nargin < 10 || isempty(Taentcons)
        Taentcons = 1; % °C
    end
    if nargin < 11 || isempty(DTfluc)
        DTfluc = 2; % °C
    end
    if nargin < 12 || isempty(dt2)
        dt2 = 5; % min
    end
    if nargin < 13 || isempty(Hrent)
        Hrent = 95; % %
    end
    if nargin < 14 || isempty(Tevapo)
        Tevapo = Taentcons - 12; % °C (température évaporateur par défaut)
    end
    if nargin < 15 || isempty(qualite_entrepot)
        qualite_entrepot = 'industriel'; % Meilleure qualité par défaut
    end
    
    % Conversion du paramètre Affichage en booléen si nécessaire
    if ~islogical(Affichage)
        Affichage = logical(Affichage);
    end
    
    % Validation de la qualité de l'entrepôt
    qualites_valides = {'economique', 'standard', 'haute_performance', 'industriel'};
    if ~any(strcmpi(qualite_entrepot, qualites_valides))
        warning('Qualité "%s" non reconnue. Utilisation de "industriel".', qualite_entrepot);
        qualite_entrepot = 'industriel';
    end
    
    %% VALIDATION DES ENTRÉES
    if Laent <= 0 || Loent <= 0 || Hauent <= 0
        error('Les dimensions de l''entrepôt doivent être strictement positives');
    end
    if mod(length(lstTyp), 2) ~= 0
        error('lstTyp doit contenir des paires {type, masse, type, masse, ...}');
    end
    if np < 0 || nh < 0 || nh > 24
        error('Paramètres personnel invalides (np >= 0, 0 <= nh <= 24)');
    end
    if dt2 <= 0
        error('dt2 doit être strictement positif');
    end
    
    %% CALCUL DES DIMENSIONS
    % Calcul du volume et des surfaces
    Volume = Laent * Loent * Hauent; % m³
    Surface_sol = Laent * Loent; % m²
    Surface_plafond = Surface_sol; % m²
    Surface_murs = 2 * (Laent + Loent) * Hauent; % m²
    Surface_totale = Surface_sol + Surface_plafond + Surface_murs; % m²
    
    %% AFFICHAGE DES PARAMÈTRES D'ENTRÉE
    if Affichage
        fprintf('\n========================================================\n');
        fprintf('    CALCUL BILAN THERMIQUE ENTREPÔT FRIGORIFIQUE\n');
        fprintf('========================================================\n\n');
        fprintf('--- DIMENSIONS DE L''ENTREPÔT ---\n');
        fprintf('  Largeur  : %.1f m\n', Laent);
        fprintf('  Longueur : %.1f m\n', Loent);
        fprintf('  Hauteur  : %.1f m\n', Hauent);
    
        fprintf('  Volume   : %.0f m³\n', Volume);
        fprintf('  Surface totale : %.0f m² (sol: %.0f, plafond: %.0f, murs: %.0f)\n', ...
            Surface_totale, Surface_sol, Surface_plafond, Surface_murs);
        
        fprintf('\n--- CONDITIONS ATMOSPHÉRIQUES ---\n');
        fprintf('  Température extérieure : %.1f °C\n', Tatm);
        fprintf('  Humidité relative ext. : %.0f %%\n', Hratm);
        fprintf('  Température consigne   : %.1f °C\n', Taentcons);
        fprintf('  Humidité relative int. : %.0f %%\n', Hrent);
        fprintf('  Écart température ΔT   : %.1f °C\n', DTfluc);
        fprintf('  Température évaporateur: %.1f °C\n', Tevapo);
        fprintf('  Qualité entrepôt       : %s\n', qualite_entrepot);
        
        fprintf('\n--- PRODUITS STOCKÉS ---\n');
        Masse_totale = 0;
        for i = 1:2:length(lstTyp)
            type_produit = lstTyp{i};
            masse_produit = lstTyp{i+1};
            fprintf('  %s : %.0f kg\n', type_produit, masse_produit);
            Masse_totale = Masse_totale + masse_produit;
        end
        fprintf('  Masse totale : %.0f kg (%.0f tonnes)\n', Masse_totale, Masse_totale/1000);
        
        fprintf('\n--- PERSONNEL ---\n');
        fprintf('  Nombre de personnes : %d\n', np);
        fprintf('  Heures de présence  : %.1f h/jour\n', nh);
    end
    
    % Calcul de la masse totale (mode silencieux)
    if ~Affichage
        Masse_totale = 0;
        for i = 1:2:length(lstTyp)
            masse_produit = lstTyp{i+1};
            Masse_totale = Masse_totale + masse_produit;
        end
    end
    
    %% 1. PROPRIÉTÉS DE L'AIR ET DE L'AIR HUMIDE
    if Affichage
        fprintf('\n========================================================\n');
        fprintf('ÉTAPE 1: CALCUL DES PROPRIÉTÉS THERMOPHYSIQUES\n');
        fprintf('========================================================\n');
    end
    
    % Air extérieur
    air_ext = air_properties(false, Tatm);
    moist_ext = moist_air_properties(false, Tatm, Hratm);
    
    % Air intérieur (à la température de consigne)
    air_int = air_properties(false, Taentcons);
    moist_int = moist_air_properties(false, Taentcons, Hrent);
    
    % Air intérieur (à température maximale Taentcons + DTfluc)
    Taent_max = Taentcons + DTfluc;
    air_int_max = air_properties(false, Taent_max);
    moist_int_max = moist_air_properties(false, Taent_max, Hrent);
    
    % Air à la température de l'évaporateur (pour la déshumidification)
    % Note: air_properties n'accepte que T >= 0°C, donc on utilise 0°C si Tevapo < 0
    if Tevapo >= 0
        air_evapo = air_properties(false, Tevapo);
    else
        air_evapo = air_properties(false, 0); % Approximation pour Tevapo < 0
        % Correction de la masse volumique pour température négative (loi des gaz parfaits)
        air_evapo.Ro = air_evapo.Ro * (273.15) / (273.15 + Tevapo);
        air_evapo.Cp = air_evapo.Cp; % Cp varie peu avec T pour l'air
    end
    moist_evapo = moist_air_properties(false, max(Tevapo, -20), 100); % Saturation à Tevapo
    
    if Affichage
        fprintf('Propriétés air extérieur (%.1f°C, %.0f%% HR):\n', Tatm, Hratm);
        fprintf('  Masse volumique : %.3f kg/m³\n', air_ext.Ro);
        fprintf('  Cp : %.1f J/(kg·K)\n', air_ext.Cp);
        fprintf('  Teneur en eau : %.3f g/kg_air_sec\n', moist_ext.x);
        
        fprintf('Propriétés air intérieur consigne (%.1f°C, %.0f%% HR):\n', Taentcons, Hrent);
        fprintf('  Masse volumique : %.3f kg/m³\n', air_int.Ro);
        fprintf('  Cp : %.1f J/(kg·K)\n', air_int.Cp);
        fprintf('  Teneur en eau : %.3f g/kg_air_sec\n', moist_int.x);
        
        if Tevapo >= 0
            fprintf('Propriétés air à température évaporateur (%.1f°C, saturation):\n', Tevapo);
        else
            fprintf('Propriétés air à température évaporateur (%.1f°C, saturation - approximation):\n', Tevapo);
        end
        fprintf('  Masse volumique : %.3f kg/m³\n', air_evapo.Ro);
        fprintf('  Teneur en eau saturée : %.3f g/kg_air_sec\n', moist_evapo.x);
    end
    
    %% 2. ISOLATION ET COEFFICIENT U
    if Affichage
        fprintf('\n========================================================\n');
        fprintf('ÉTAPE 2: CARACTÉRISTIQUES D''ISOLATION\n');
        fprintf('========================================================\n');
    end
    
    % Utilisation de la qualité de l'entrepôt pour l'isolation
    isolation = preconiser_isolation_frigorifique(Volume, Taentcons, qualite_entrepot);
    
    if Affichage
        fprintf('Isolation recommandée (%s):\n', isolation.caracteristiques_entrepot.regime_thermique);
        fprintf('  Qualité sélectionnée  : %s\n', qualite_entrepot);
        fprintf('  Matériau : %s\n', isolation.isolants_preconises.principal);
        fprintf('  Épaisseur sol     : %d mm (U = %.3f W/m²K)\n', ...
            isolation.epaisseurs_mm.sol, isolation.coefficients_u_W_m2K.sol);
        fprintf('  Épaisseur parois  : %d mm (U = %.3f W/m²K)\n', ...
            isolation.epaisseurs_mm.parois, isolation.coefficients_u_W_m2K.parois);
        fprintf('  Épaisseur plafond : %d mm (U = %.3f W/m²K)\n', ...
            isolation.epaisseurs_mm.plafond, isolation.coefficients_u_W_m2K.plafond);
    end
    
    U_sol = isolation.coefficients_u_W_m2K.sol; % W/m²K
    U_parois = isolation.coefficients_u_W_m2K.parois; % W/m²K
    U_plafond = isolation.coefficients_u_W_m2K.plafond; % W/m²K
    
    %% 3. APPORTS THERMIQUES PAR LES PAROIS (Q1)
    if Affichage
        fprintf('\n========================================================\n');
        fprintf('ÉTAPE 3: APPORTS THERMIQUES PAR TRANSMISSION (PAROIS)\n');
        fprintf('========================================================\n');
    end
    
    DeltaT = Tatm - Taentcons; % °C
    
    % Puissance thermique par surface
    Q1_sol = U_sol * Surface_sol * DeltaT; % W
    Q1_parois = U_parois * Surface_murs * DeltaT; % W
    Q1_plafond = U_plafond * Surface_plafond * DeltaT; % W
    Q1_total = Q1_sol + Q1_parois + Q1_plafond; % W
    
    if Affichage
        fprintf('Différence de température (Tatm - Taent) : %.1f °C\n', DeltaT);
        fprintf('Apports thermiques par transmission:\n');
        fprintf('  Sol      : %.2f W (%.2f kW)\n', Q1_sol, Q1_sol/1000);
        fprintf('  Parois   : %.2f W (%.2f kW)\n', Q1_parois, Q1_parois/1000);
        fprintf('  Plafond  : %.2f W (%.2f kW)\n', Q1_plafond, Q1_plafond/1000);
        fprintf('  TOTAL Q1 : %.2f W (%.2f kW)\n', Q1_total, Q1_total/1000);
    end
    
    %% 4. RENOUVELLEMENT D'AIR (Q2)
    if Affichage
        fprintf('\n========================================================\n');
        fprintf('ÉTAPE 4: APPORTS PAR RENOUVELLEMENT D''AIR\n');
        fprintf('========================================================\n');
    end
    
    [TRN, qv, qvm3h, erreur_trn, extrap] = taux_renouvellement_air_frigo(Volume, false);
    
    if erreur_trn ~= 0
        error('Erreur dans le calcul du taux de renouvellement d''air');
    end
    
    % Facteur de correction selon la qualité de l'entrepôt
    % La qualité impacte l'étanchéité et donc le taux de renouvellement
    switch lower(qualite_entrepot)
        case 'economique'
            facteur_etancheite = 1.5;   % +50% de fuites d'air
            desc_etancheite = 'Étanchéité faible (économique)';
        case 'standard'
            facteur_etancheite = 1.2;   % +20% de fuites d'air
            desc_etancheite = 'Étanchéité standard';
        case 'haute_performance'
            facteur_etancheite = 0.9;   % -10% de fuites d'air
            desc_etancheite = 'Étanchéité renforcée (haute performance)';
        case 'industriel'
            facteur_etancheite = 0.7;   % -30% de fuites d'air
            desc_etancheite = 'Étanchéité maximale (industriel)';
        otherwise
            facteur_etancheite = 1.0;
            desc_etancheite = 'Étanchéité standard';
    end
    
    % Application du facteur d'étanchéité
    TRN.min = TRN.min * facteur_etancheite;
    TRN.moy = TRN.moy * facteur_etancheite;
    TRN.max = TRN.max * facteur_etancheite;
    qv.min = qv.min * facteur_etancheite;
    qv.moy = qv.moy * facteur_etancheite;
    qv.max = qv.max * facteur_etancheite;
    qvm3h.min = qvm3h.min * facteur_etancheite;
    qvm3h.moy = qvm3h.moy * facteur_etancheite;
    qvm3h.max = qvm3h.max * facteur_etancheite;
    
    if Affichage
        fprintf('Taux de renouvellement d''air:\n');
        fprintf('  TRN moyen : %.3g vol/jour\n', TRN.moy);
        fprintf('  Débit volumique moyen : %.3g m³/h (%.4g m³/s)\n', qvm3h.moy, qv.moy);
        fprintf('  %s\n', desc_etancheite);
        fprintf('  Facteur d''étanchéité appliqué: %.2f\n', facteur_etancheite);
    end
    
    % Débit massique d'air sec entrant (utilise densité extérieure)
    qm_air_sec = qv.moy * air_ext.Ro; % kg/s d'air sec
    
    % Chaleur sensible de l'air
    Q2_sensible = qm_air_sec * air_ext.Cp * DeltaT; % W
    
    % Chaleur latente due à l'humidité
    % Différence de teneur en eau entre extérieur et intérieur
    Delta_x = moist_ext.W - moist_int.W; % kg_eau/kg_air_sec
    
    % Chaleur latente de condensation (si l'air extérieur est plus humide)
    eau_props = water_properties(false, 20);
    h_vap = eau_props.hvap; % J/kg (enthalpie de vaporisation)
    h_fus = eau_props.hfus; % J/kg (enthalpie de fusion)
    
    if Delta_x > 0
        Q2_latente = qm_air_sec * Delta_x * h_vap; % W
    else
        Q2_latente = 0; % Pas de condensation
    end
    
    Q2_total = Q2_sensible + Q2_latente; % W
    
    if Affichage
        fprintf('Apports thermiques par renouvellement d''air:\n');
        fprintf('  Débit massique air sec : %.4f kg/s\n', qm_air_sec);
        fprintf('  Chaleur sensible : %.2f W (%.2f kW)\n', Q2_sensible, Q2_sensible/1000);
        fprintf('  Δx (humidité)    : %.6f kg_eau/kg_air_sec\n', Delta_x);
        fprintf('  Chaleur latente  : %.2f W (%.2f kW)\n', Q2_latente, Q2_latente/1000);
        fprintf('  TOTAL Q2         : %.2f W (%.2f kW)\n', Q2_total, Q2_total/1000);
    end
    
    %% 5. ÉCLAIRAGE (Q3)
    if Affichage
        fprintf('\n========================================================\n');
        fprintf('ÉTAPE 5: APPORTS PAR ÉCLAIRAGE\n');
        fprintf('========================================================\n');
    end
    
    % Choix de la technologie d'éclairage selon la qualité de l'entrepôt
    switch lower(qualite_entrepot)
        case 'economique'
            type_eclairage = 'sodium';          % Moins cher mais moins efficace
        case 'standard'
            type_eclairage = 'led_standard';    % Bon compromis
        case 'haute_performance'
            type_eclairage = 'led_haute_performance';  % Meilleure efficacité
        case 'industriel'
            type_eclairage = 'led_haute_performance';  % Meilleure efficacité
        otherwise
            type_eclairage = 'led_standard';
    end
    
    eclairage = calculer_puissance_eclairage(Surface_sol, type_eclairage, false);
    
    % Puissance moyenne (en considérant un fonctionnement partiel)
    Q3_eclairage = eclairage.Pmax_W; % W
    
    if Affichage
        fprintf('Éclairage (%s):\n', eclairage.technologie);
        fprintf('  Qualité entrepôt : %s\n', qualite_entrepot);
        fprintf('  Type sélectionné : %s\n', type_eclairage);
        fprintf('  Puissance installée : %.1f W/m²\n', eclairage.puissance_W_m2);
        fprintf('  Puissance totale    : %.0f W (%.2f kW)\n', Q3_eclairage, Q3_eclairage/1000);
        fprintf('  Efficacité énergétique : %s\n', eclairage.efficacite);
    end
    
    %% 6. PERSONNES (Q4)
    if Affichage
        fprintf('\n========================================================\n');
        fprintf('ÉTAPE 6: APPORTS PAR LES PERSONNES\n');
        fprintf('========================================================\n');
    end
    
    personnes = calculer_puissance_thermique_personnes(np, Taentcons, false);
    
    % Puissance moyenne par personne
    Q4_personnes = personnes.Pmax_W; % W (puissance maximale instantanée)
    
    % Apport journalier moyen (en tenant compte des heures de présence)
    facteur_presence = nh / 24; % Fraction du temps de présence
    Q4_moyen = Q4_personnes * facteur_presence; % W moyen sur 24h
    
    if Affichage
        fprintf('Apports thermiques par les personnes:\n');
        fprintf('  Nombre de personnes : %d\n', np);
        fprintf('  Puissance par personne (max) : %.0f W\n', personnes.Pmax_par_pers);
        fprintf('  Puissance totale instantanée : %.0f W (%.2f kW)\n', Q4_personnes, Q4_personnes/1000);
        fprintf('  Heures de présence : %.1f h/jour (facteur: %.2f)\n', nh, facteur_presence);
        fprintf('  Puissance moyenne sur 24h : %.0f W (%.2f kW)\n', Q4_moyen, Q4_moyen/1000);
    end
    
    %% 7. RESPIRATION ET TRANSPIRATION DES PRODUITS (Q5)
    if Affichage
        fprintf('\n========================================================\n');
        fprintf('ÉTAPE 7: APPORTS PAR RESPIRATION ET TRANSPIRATION\n');
        fprintf('========================================================\n');
    end
    
    Q5_respiration_total = 0; % W (chaleur de respiration)
    Q5_transpiration_eau_total = 0; % kg/s (débit d'eau transpiré)
    
    for i = 1:2:length(lstTyp)
        type_produit = lstTyp{i};
        masse_produit = lstTyp{i+1};
        
        % Normalisation du nom du produit (minuscules, suppression espaces)
        produit_lower = lower(strtrim(type_produit));
        
        % === CALCUL DE LA CHALEUR DE RESPIRATION ===
        [Q_respir_produit, q_specifique_kJkg24h, erreur_respir] = ...
            chaleur_respiration_produit(produit_lower, masse_produit, Taentcons, false);
        
        if erreur_respir == 0
            % Ajout de la chaleur de respiration
            Q5_respiration_total = Q5_respiration_total + Q_respir_produit;
            
            % === CALCUL DE LA TRANSPIRATION ===
            [qm_transpiration, perte_pourcent_mois, erreur_transp] = ...
                transpiration_produit(produit_lower, masse_produit, Taentcons, Hrent/100, false);
            
            if erreur_transp == 0
                % Ajout du débit d'eau transpiré
                Q5_transpiration_eau_total = Q5_transpiration_eau_total + qm_transpiration;
                
                if Affichage
                    fprintf('  %s (%.0f kg = %.1f tonnes)\n', type_produit, masse_produit, masse_produit/1000);
                    fprintf('    ✓ Chaleur de respiration : %.2f kJ/kg/24h → %.0f W (%.2f kW)\n', ...
                        q_specifique_kJkg24h, Q_respir_produit, Q_respir_produit/1000);
                    fprintf('    ⚠️  Transpiration : données non disponibles\n');
                end
            end
        else
            % Produit non trouvé
            if Affichage
                fprintf('  %s : ❌ Produit non trouvé dans la base de données\n', type_produit);
                fprintf('      Vérifier le nom du produit (au singulier, minuscules)\n');
                fprintf('      Exemples: ''pomme'', ''tomate'', ''carotte'', ''boeuf''\n');
            end
        end
    end
    
    if Affichage
        fprintf('\n--- TOTAL APPORTS PRODUITS ---\n');
        fprintf('  Chaleur de respiration (Q5) : %.2f W (%.2f kW)\n', ...
            Q5_respiration_total, Q5_respiration_total/1000);
        fprintf('  Débit eau transpiré : %.6f kg/s (%.2f kg/h)\n', ...
            Q5_transpiration_eau_total, Q5_transpiration_eau_total*3600);
    end
    
    %% 7bis. CALCUL COMPLET DE LA DÉSHUMIDIFICATION (AIR + PRODUITS)
    if Affichage
        fprintf('\n========================================================\n');
        fprintf('ÉTAPE 7bis: DÉSHUMIDIFICATION TOTALE (AIR + PRODUITS)\n');
        fprintf('========================================================\n');
    end
    
    % Calcul des variables de déshumidification de l'air (étape 4bis déplacée ici)
    % Teneur en eau de l'air extérieur
    W_ext = moist_ext.W; % kg_eau/kg_air_sec
    
    % Teneur en eau de l'air saturé à Tevapo
    W_evapo = moist_evapo.W; % kg_eau/kg_air_sec (saturation à Tevapo)
    
    % Masse d'eau condensée/givrée par kg d'air sec (provenant de l'air extérieur)
    Delta_W_deshumid_air = W_ext - W_evapo; % kg_eau/kg_air_sec
    
    % Débit massique d'eau à condenser/givrer provenant de l'air extérieur
    if Delta_W_deshumid_air > 0
        qm_eau_condensee_air = qm_air_sec * Delta_W_deshumid_air; % kg_eau/s
    else
        qm_eau_condensee_air = 0; % Pas de déshumidification nécessaire
        Delta_W_deshumid_air = 0;
    end
    
    % Détermination du régime de déshumidification
    if Tevapo >= 0
        regime_deshumid = 'condensation';
    else
        regime_deshumid = 'givrage';
    end
    
    % Puissance thermique de déshumidification de l'air
    if Tevapo >= 0
        % Condensation uniquement (température évaporateur positive)
        Q2bis_deshumid_air = qm_eau_condensee_air * h_vap; % W (air extérieur)
    else
        % Givrage (température évaporateur négative)
        Q2bis_deshumid_air = qm_eau_condensee_air * (h_vap + h_fus); % W (air extérieur)
    end
    
    % Calcul de la puissance thermique pour extraire l'eau transpiré par les produits
    if Tevapo >= 0
        % Condensation uniquement
        Q5_deshumid_produits = Q5_transpiration_eau_total * h_vap; % W
    else
        % Givrage (condensation + solidification)
        Q5_deshumid_produits = Q5_transpiration_eau_total * (h_vap + h_fus); % W
    end
    
    % Débit total d'eau à extraire (air + produits)
    qm_eau_total = qm_eau_condensee_air + Q5_transpiration_eau_total; % kg/s
    
    % Puissance totale de déshumidification (air + produits)
    Q2bis_total = Q2bis_deshumid_air + Q5_deshumid_produits; % W
    
    if Affichage
        fprintf('Bilan complet de déshumidification:\n');
        fprintf('  Température évaporateur : %.1f °C\n', Tevapo);
        fprintf('  Régime : %s\n', regime_deshumid);
        
        fprintf('\n--- Sources d''humidité ---\n');
        fprintf('  Eau de l''air extérieur : %.6f kg/s (%.2f kg/h)\n', ...
            qm_eau_condensee_air, qm_eau_condensee_air*3600);
        fprintf('  Eau transpiré produits : %.6f kg/s (%.2f kg/h)\n', ...
            Q5_transpiration_eau_total, Q5_transpiration_eau_total*3600);
        fprintf('  TOTAL EAU À EXTRAIRE   : %.6f kg/s (%.2f kg/h)\n', ...
            qm_eau_total, qm_eau_total*3600);
        
        fprintf('\n--- Puissances thermiques ---\n');
        fprintf('  Déshumidification air       : %.2f W (%.2f kW)\n', ...
            Q2bis_deshumid_air, Q2bis_deshumid_air/1000);
        fprintf('  Déshumidification produits  : %.2f W (%.2f kW)\n', ...
            Q5_deshumid_produits, Q5_deshumid_produits/1000);
        fprintf('  TOTAL Q2bis                 : %.2f W (%.2f kW)\n', ...
            Q2bis_total, Q2bis_total/1000);
        
        % Ratio eau produits / eau totale
        if qm_eau_total > 0
            ratio_produits = (Q5_transpiration_eau_total / qm_eau_total) * 100;
            fprintf('\n  Part de l''eau des produits : %.1f%%\n', ratio_produits);
            
            if ratio_produits > 30
                fprintf('  ⚠️  La transpiration des produits représente une part importante!\n');
                fprintf('      Optimiser la circulation d''air et le contrôle d''humidité.\n');
            end
        end
        
        if Tevapo < 0
            fprintf('\n⚠️  ATTENTION: Givrage de l''évaporateur prévu!\n');
            fprintf('    Prévoir des cycles de dégivrage réguliers.\n');
            temps_degivrage_h = 2; % Estimation: dégivrage toutes les 2h
            fprintf('    Fréquence dégivrage recommandée: toutes les %.0f heures\n', temps_degivrage_h);
        end
    end
    
    %% 8. BILAN THERMIQUE TOTAL
    if Affichage
        fprintf('\n========================================================\n');
        fprintf('ÉTAPE 8: BILAN THERMIQUE TOTAL\n');
        fprintf('========================================================\n');
    end
    
    % Puissance totale moyenne sur 24h (pour Pref1)
    % Inclut maintenant la déshumidification
    Q_total_moyen = Q1_total + Q2_total + Q2bis_total + Q3_eclairage + Q4_moyen + Q5_respiration_total; % W
    
    if Affichage
        fprintf('Récapitulatif des apports thermiques (moyens sur 24h):\n');
        fprintf('  Q1    - Transmission parois      : %8.2f kW (%5.1f%%)\n', Q1_total/1000, 100*Q1_total/Q_total_moyen);
        fprintf('  Q2    - Renouvellement air       : %8.2f kW (%5.1f%%)\n', Q2_total/1000, 100*Q2_total/Q_total_moyen);
        fprintf('  Q2bis - Déshumidification        : %8.2f kW (%5.1f%%)\n', Q2bis_total/1000, 100*Q2bis_total/Q_total_moyen);
        fprintf('  Q3    - Éclairage                : %8.2f kW (%5.1f%%)\n', Q3_eclairage/1000, 100*Q3_eclairage/Q_total_moyen);
        fprintf('  Q4    - Personnes (moyenne)      : %8.2f kW (%5.1f%%)\n', Q4_moyen/1000, 100*Q4_moyen/Q_total_moyen);
        fprintf('  Q5    - Respiration produits     : %8.2f kW (%5.1f%%)\n', Q5_respiration_total/1000, 100*Q5_respiration_total/Q_total_moyen);
        fprintf('  ----------------------------------------\n');
        fprintf('  TOTAL (Pref1)                    : %8.2f kW\n', Q_total_moyen/1000);
    end
    
    Pref1 = Q_total_moyen / 1000; % kW
    
    %% 9. CALCUL DE dt1
    if Affichage
        fprintf('\n========================================================\n');
        fprintf('ÉTAPE 9: CALCUL DU TEMPS dt1\n');
        fprintf('========================================================\n');
    end
    
    % Masse d'air dans l'entrepôt
    masse_air = Volume * air_int.Ro; % kg
    
    % Énergie nécessaire pour compenser Q2 pendant 1 seconde
    Energie_Q2_par_sec = Q2_total; % J/s = W
    
    if Pref1 * 1000 >= Q2_total
        dt1 = 60; % min (temps arbitraire de référence)
        if Affichage
            fprintf('La puissance Pref1 (%.2f kW) est suffisante pour compenser\n', Pref1);
            fprintf('continuellement les apports de renouvellement d''air Q2 (%.2f kW).\n', Q2_total/1000);
            fprintf('Temps de référence dt1 : %.1f min\n', dt1);
        end
    else
        % Cas où Pref1 < Q2 (situation anormale)
        dt1 = NaN;
        if Affichage
            fprintf('ATTENTION: Pref1 (%.2f kW) < Q2 (%.2f kW)\n', Pref1, Q2_total/1000);
            fprintf('Le système ne peut pas compenser les apports d''air!\n');
        end
    end
    
    %% 10. CALCUL DE Pref2
    if Affichage
        fprintf('\n========================================================\n');
        fprintf('ÉTAPE 10: CALCUL DE LA PUISSANCE Pref2\n');
        fprintf('========================================================\n');
    end
    
    % Pref2 doit permettre de refroidir l'air de (Taentcons + DTfluc) à Taentcons
    % en dt2 minutes, tout en compensant les apports thermiques pendant ce temps
    
    % Masse d'air à refroidir
    masse_air_refroidir = Volume * air_int_max.Ro; % kg
    
    % Énergie pour refroidir l'air de DTfluc
    Energie_refroidissement = masse_air_refroidir * air_int_max.Cp * DTfluc; % J
    
    % Temps dt2 en secondes
    dt2_sec = dt2 * 60; % s
    
    % Puissance nécessaire pour le refroidissement seul
    P_refroidissement = Energie_refroidissement / dt2_sec; % W
    
    % Apports thermiques pendant dt2 (en supposant qu'ils continuent)
    % Apports continus pendant dt2:
    Q_apports_pendant_dt2 = Q1_total + Q2_total + Q2bis_total + Q3_eclairage + Q4_personnes + Q5_respiration_total; % W
    
    % Puissance totale nécessaire Pref2
    Pref2_W = P_refroidissement + Q_apports_pendant_dt2; % W
    Pref2 = Pref2_W / 1000; % kW
    
    if Affichage
        fprintf('Conditions pour Pref2:\n');
        fprintf('  Température initiale : %.1f °C (Taentcons + DTfluc)\n', Taent_max);
        fprintf('  Température finale   : %.1f °C (Taentcons)\n', Taentcons);
        fprintf('  Écart à compenser    : %.1f °C\n', DTfluc);
        fprintf('  Temps requis dt2     : %.1f min (%.0f s)\n', dt2, dt2_sec);
        fprintf('\nCalcul de Pref2:\n');
        fprintf('  Masse d''air : %.1f kg\n', masse_air_refroidir);
        fprintf('  Énergie de refroidissement : %.2f MJ\n', Energie_refroidissement/1e6);
        fprintf('  Puissance refroidissement  : %.2f kW\n', P_refroidissement/1000);
        fprintf('  Apports thermiques continus: %.2f kW\n', Q_apports_pendant_dt2/1000);
        fprintf('  ----------------------------------------\n');
        fprintf('  TOTAL Pref2                : %.2f kW\n', Pref2);
    end
    
    dt2_out = dt2; % min (retour du paramètre d'entrée)
    
    %% 11. RÉSUMÉ FINAL
    if Affichage
        fprintf('\n========================================================\n');
        fprintf('RÉSUMÉ FINAL - BESOINS EN PUISSANCE FRIGORIFIQUE\n');
        fprintf('========================================================\n');
        fprintf('Entrepôt: %.0f m³ (%.1f x %.1f x %.1f m)\n', Volume, Loent, Laent, Hauent);
        fprintf('Qualité: %s\n', qualite_entrepot);
        fprintf('Température: %.1f°C (consigne) ± %.1f°C (fluctuation)\n', Taentcons, DTfluc);
        fprintf('Masse stockée: %.0f tonnes\n', Masse_totale/1000);
        fprintf('\nPUISSANCES FRIGORIFIQUES REQUISES:\n');
        fprintf('  Pref1 (moyenne 24h)      : %.2f kW\n', Pref1);
        fprintf('  dt1 (temps référence)    : %.1f min\n', dt1);
        fprintf('  Pref2 (puissance pointe) : %.2f kW\n', Pref2);
        fprintf('  dt2 (temps refroidissement): %.1f min\n', dt2_out);
        fprintf('\nRAPPORT Pref2/Pref1: %.2f (facteur de pointe)\n', Pref2/Pref1);
        fprintf('\nRECOMMANDATIONS:\n');
        
        % Recommandations selon la qualité
        if strcmpi(qualite_entrepot, 'economique')
            fprintf('  💡 Qualité économique détectée:\n');
            fprintf('      - Prévoir un suivi renforcé de la consommation énergétique\n');
            fprintf('      - Envisager un upgrade vers "standard" pour réduire les coûts\n');
        elseif strcmpi(qualite_entrepot, 'standard')
            fprintf('  ℹ️  Qualité standard - bon compromis coût/performance.\n');
            fprintf('      - Upgrade vers "haute_performance" pour économies long terme\n');
        elseif strcmpi(qualite_entrepot, 'haute_performance')
            fprintf('  ✓  Qualité haute performance - excellente efficacité énergétique.\n');
        else % industriel
            fprintf('  ⭐ Qualité industrielle - performances optimales.\n');
            fprintf('      - Maintenance préventive recommandée pour maintenir les performances\n');
        end
        
        if Pref2/Pref1 > 3
            fprintf('  ⚠️  Facteur de pointe élevé (>3). Envisager:\n');
            fprintf('      - Réduire DTfluc (meilleure régulation)\n');
            fprintf('      - Augmenter dt2 (temps de refroidissement)\n');
            fprintf('      - Améliorer l''isolation thermique\n');
        elseif Pref2/Pref1 > 2
            fprintf('  ℹ️  Facteur de pointe modéré (2-3). Configuration acceptable.\n');
        else
            fprintf('  ✓  Facteur de pointe faible (<2). Configuration optimale.\n');
        end
        
        if Q2_total/Q_total_moyen > 0.4
            fprintf('  ℹ️  Les apports par renouvellement d''air sont importants (>40%%).\n');
            fprintf('      Optimiser l''étanchéité et les sas d''entrée.\n');
        end
        
        if (Q2_total + Q2bis_total)/Q_total_moyen > 0.4
            fprintf('  ℹ️  Les apports totaux liés à l''air (Q2+Q2bis) sont importants (>40%%).\n');
            fprintf('      Considérer un système de déshumidification séparé.\n');
        end
        
        if Q1_total/Q_total_moyen > 0.3
            fprintf('  ℹ️  Les déperditions par transmission sont importantes (>30%%).\n');
            fprintf('      Vérifier l''isolation et traiter les ponts thermiques.\n');
        end
        
        if Tevapo < 0
            fprintf('  ⚠️  Évaporateur en régime de givrage (Tevapo < 0°C).\n');
            fprintf('      Prévoir maintenance régulière et cycles de dégivrage.\n');
        end
        
        fprintf('\n========================================================\n');
        fprintf('         FIN DU CALCUL - BILAN FRIGORIFIQUE\n');
        fprintf('========================================================\n\n');
    end

    Pref1_kW=Pref1
    Pref2_kW=Pref2
    dt1_min=dt1
    dt2_min=dt2_out
end
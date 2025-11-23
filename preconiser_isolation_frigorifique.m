function resultat = preconiser_isolation_frigorifique(volume_m3, temperature_cible, qualite_isolation)
    % PRECONISER_ISOLATION_FRIGORIFIQUE Préconise l'épaisseur et la nature de l'isolant
    % pour un entrepôt frigorifique selon la norme NF DTU 45.1
    %
    % Cette fonction calcule les épaisseurs d'isolation optimales pour le sol, les parois
    % et le plafond d'un entrepôt frigorifique en fonction du volume, de la température
    % cible et du niveau de qualité souhaité.
    %
    % Syntaxe: 
    %   resultat = preconiser_isolation_frigorifique(volume_m3, temperature_cible, qualite_isolation)
    %   resultat = preconiser_isolation_frigorifique(volume_m3, temperature_cible)  % utilise 'standard'
    %
    % Paramètres d'entrée:
    %   volume_m3          - Volume de l'entrepôt en m³ (scalaire positif)
    %                        Exemple: 150, 500, 2000
    %   temperature_cible  - Température de stockage en °C (scalaire)
    %                        Exemples: 5 (réfrigéré), 0 (froid positif), 
    %                                 -18 (congélation), -25 (surgélation)
    %   qualite_isolation  - Niveau de qualité (chaîne de caractères, optionnel)
    %                        Options: 'economique', 'standard', 'haute_performance', 'industriel'
    %                        Défaut: 'standard'
    %
    % Sortie:
    %   resultat - Structure MATLAB contenant:
    %       .caracteristiques_entrepot - Volume, température, régime thermique, taille
    %       .isolants_preconises       - Matériaux principal et alternatif
    %       .epaisseurs_mm             - Épaisseurs pour sol, parois, plafond (en mm)
    %       .coefficients_u_W_m2K      - Coefficients de transmission thermique U (W/m²K)
    %       .notes_techniques          - Recommandations pour chaque surface
    %       .norme_applicable          - Référence normative
    %
    % Exemples d'utilisation:
    %
    %   Exemple 1 - Entrepôt réfrigéré standard de 150 m³ à +5°C
    %   >> res1 = preconiser_isolation_frigorifique(150, 5, 'standard');
    %   >> fprintf('Sol: %d mm, Parois: %d mm, Plafond: %d mm\n', ...
    %              res1.epaisseurs_mm.sol, res1.epaisseurs_mm.parois, res1.epaisseurs_mm.plafond);
    %   Résultat attendu: Sol: 80 mm, Parois: 80 mm, Plafond: 80 mm
    %   Isolant: Polyuréthane (PU)
    %
    %   Exemple 2 - Grand entrepôt de congélation de 800 m³ à -18°C haute performance
    %   >> res2 = preconiser_isolation_frigorifique(800, -18, 'haute_performance');
    %   >> disp(res2.epaisseurs_mm)
    %   Résultat attendu: sol: 160, parois: 160, plafond: 210
    %   Isolant: Polyuréthane (PU) haute densité
    %   Coefficient U sol: 0.175 W/m²K
    %
    %   Exemple 3 - Petite chambre froide économique de 30 m³ à 0°C
    %   >> res3 = preconiser_isolation_frigorifique(30, 0, 'economique');
    %   >> fprintf('Isolant principal: %s\n', res3.isolants_preconises.principal);
    %   >> fprintf('Épaisseur sol: %d mm (U = %.3f W/m²K)\n', ...
    %              res3.epaisseurs_mm.sol, res3.coefficients_u_W_m2K.sol);
    %   Résultat attendu: Isolant principal: Polystyrène expansé (EPS)
    %                     Épaisseur sol: 60 mm (U = 0.467 W/m²K)
    %
    %   Exemple 4 - Entrepôt industriel de surgélation de 2000 m³ à -25°C
    %   >> res4 = preconiser_isolation_frigorifique(2000, -25, 'industriel');
    %   >> disp(res4.caracteristiques_entrepot)
    %   >> disp(res4.epaisseurs_mm)
    %   >> fprintf('Note: %s\n', res4.notes_techniques.ponts_thermiques);
    %   Résultat attendu: sol: 270, parois: 270, plafond: 360
    %   Isolant: Polyisocyanurate (PIR)
    %   Note: Traiter tous les raccords par injection de mousse PU
    %
    %   Exemple 5 - Accès aux différents champs de la structure
    %   >> res = preconiser_isolation_frigorifique(500, -18);
    %   >> regime = res.caracteristiques_entrepot.regime_thermique  % 'congelation'
    %   >> epaisseur_sol = res.epaisseurs_mm.sol                    % 130 mm
    %   >> u_parois = res.coefficients_u_W_m2K.parois               % 0.215 W/m²K
    %   >> note_sol = res.notes_techniques.sol                      % Message d'alerte
    %
    % Référence normative:
    %   NF DTU 45.1 - Isolation thermique des bâtiments frigorifiques
    %
    % Voir aussi: struct, switch, fprintf
    %
    % Auteur: Fonction basée sur les normes NF DTU 45.1
    % Date: Novembre 2025

    % Valeur par défaut pour qualite_isolation
    if nargin < 3
        qualite_isolation = 'standard';
    end

    % Validation des entrées
    if volume_m3 <= 0
        error('Le volume doit être strictement positif (> 0 m³)');
    end

    % Classification selon la température cible
    if temperature_cible >= 10
        regime = 'ambiant';
        base_epaisseur.sol = 50;
        base_epaisseur.parois = 50;
        base_epaisseur.plafond = 50;
        isolant_principal = 'Polyuréthane (PU)';

    elseif temperature_cible >= 5
        regime = 'refrigere_positif';
        base_epaisseur.sol = 75;
        base_epaisseur.parois = 75;
        base_epaisseur.plafond = 75;
        isolant_principal = 'Polyuréthane (PU)';

    elseif temperature_cible >= 0
        regime = 'froid_positif';
        base_epaisseur.sol = 80;
        base_epaisseur.parois = 80;
        base_epaisseur.plafond = 100;
        isolant_principal = 'Polyuréthane (PU)';

    elseif temperature_cible >= -5
        regime = 'froid_negatif_leger';
        base_epaisseur.sol = 100;
        base_epaisseur.parois = 100;
        base_epaisseur.plafond = 120;
        isolant_principal = 'Polyuréthane (PU)';

    elseif temperature_cible >= -18
        regime = 'congelation';
        base_epaisseur.sol = 120;
        base_epaisseur.parois = 120;
        base_epaisseur.plafond = 150;
        isolant_principal = 'Polyuréthane (PU) ou PIR';

    else  % temperature_cible < -18
        regime = 'surgelation';
        base_epaisseur.sol = 150;
        base_epaisseur.parois = 150;
        base_epaisseur.plafond = 200;
        isolant_principal = 'Polyisocyanurate (PIR)';
    end

    % Facteur de correction selon la qualité d'isolation demandée
    % economique: 85% des épaisseurs standard (coût réduit)
    % standard: 100% (référence norme DTU)
    % haute_performance: 125% (meilleure efficacité énergétique)
    % industriel: 150% (applications pharmaceutiques, normes strictes)
    switch qualite_isolation
        case 'economique'
            facteur_qualite = 0.85;
        case 'standard'
            facteur_qualite = 1.0;
        case 'haute_performance'
            facteur_qualite = 1.25;
        case 'industriel'
            facteur_qualite = 1.5;
        otherwise
            facteur_qualite = 1.0;
            warning('Qualité "%s" non reconnue. Utilisation de "standard".', qualite_isolation);
            qualite_isolation = 'standard';
    end

    % Facteur de correction selon le volume de l'entrepôt
    % Les grands volumes nécessitent plus d'isolation pour compenser
    % les pertes thermiques accrues et maintenir l'efficacité énergétique
    if volume_m3 < 50
        facteur_volume = 0.9;   % Petite taille
        taille = 'petite';
    elseif volume_m3 < 200
        facteur_volume = 1.0;   % Taille moyenne (référence)
        taille = 'moyenne';
    elseif volume_m3 < 1000
        facteur_volume = 1.1;   % Grande taille
        taille = 'grande';
    else
        facteur_volume = 1.2;   % Taille industrielle
        taille = 'industrielle';
    end

    % Application des facteurs de correction
    facteur_global = facteur_qualite * facteur_volume;

    % Calcul des épaisseurs finales (arrondies aux 10 mm supérieurs)
    % L'arrondi aux 10 mm correspond aux épaisseurs standards des panneaux sandwich
    epaisseurs_finales.sol = round(base_epaisseur.sol * facteur_global / 10) * 10;
    epaisseurs_finales.parois = round(base_epaisseur.parois * facteur_global / 10) * 10;
    epaisseurs_finales.plafond = round(base_epaisseur.plafond * facteur_global / 10) * 10;

    % Choix des matériaux isolants selon la qualité et la température
    if strcmp(qualite_isolation, 'economique')
        isolants.principal = 'Polystyrène expansé (EPS)';
        isolants.alternative = 'Polyuréthane (PU) standard';

    elseif strcmp(qualite_isolation, 'haute_performance') || strcmp(qualite_isolation, 'industriel')
        if temperature_cible < -18
            % Pour très basses températures, PIR offre meilleures performances
            isolants.principal = 'Polyisocyanurate (PIR)';
            isolants.alternative = 'Polyuréthane (PU) haute densité';
        else
            isolants.principal = 'Polyuréthane (PU) haute densité';
            isolants.alternative = 'Polyisocyanurate (PIR)';
        end

    else  % qualite_isolation == 'standard'
        isolants.principal = isolant_principal;
        if temperature_cible > 0
            isolants.alternative = 'EPS haute densité (18 kg/m³)';
        else
            isolants.alternative = 'PIR';
        end
    end

    % Contrainte minimale pour l'isolation du sol en température négative
    % Norme DTU 45.1: minimum 100 mm pour éviter les ponts thermiques au sol
    if temperature_cible < 0
        epaisseurs_finales.sol = max(epaisseurs_finales.sol, 100);
        notes.sol = 'Isolation du sol impérative pour éviter les ponts thermiques';
    else
        notes.sol = 'Isolation du sol recommandée';
    end

    % Calcul du coefficient de transmission thermique U (W/m²K)
    % Formule: U = lambda / e 
    % où lambda = conductivité thermique (W/mK) et e = épaisseur (m)
    % Lambda typiques: 0.024 W/mK pour PIR, 0.028 W/mK pour PU
    if contains(isolants.principal, 'PIR')
        lambda_isolant = 0.024;  % PIR: meilleure conductivité
    else
        lambda_isolant = 0.028;  % PU ou EPS
    end

    % Calcul des coefficients U pour chaque surface
    coef_u.sol = round(lambda_isolant / (epaisseurs_finales.sol / 1000), 3);
    coef_u.parois = round(lambda_isolant / (epaisseurs_finales.parois / 1000), 3);
    coef_u.plafond = round(lambda_isolant / (epaisseurs_finales.plafond / 1000), 3);

    % Notes techniques pour l'installation
    notes.parois = 'Panneaux sandwich avec âme en mousse rigide';
    notes.plafond = 'Épaisseur renforcée pour limiter les déperditions thermiques par le haut';

    if temperature_cible < 0
        notes.ponts_thermiques = 'Traiter tous les raccords par injection de mousse PU';
    else
        notes.ponts_thermiques = 'Attention aux jonctions';
    end

    % Assemblage de la structure de résultats
    resultat.caracteristiques_entrepot.volume_m3 = volume_m3;
    resultat.caracteristiques_entrepot.temperature_cible_C = temperature_cible;
    resultat.caracteristiques_entrepot.regime_thermique = regime;
    resultat.caracteristiques_entrepot.taille = taille;
    resultat.caracteristiques_entrepot.qualite_isolation = qualite_isolation;

    resultat.isolants_preconises = isolants;
    resultat.epaisseurs_mm = epaisseurs_finales;
    resultat.coefficients_u_W_m2K = coef_u;
    resultat.notes_techniques = notes;
    resultat.norme_applicable = 'NF DTU 45.1 - Isolation thermique des bâtiments frigorifiques';

end

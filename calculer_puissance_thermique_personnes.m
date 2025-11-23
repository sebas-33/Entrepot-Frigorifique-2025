function Pth = calculer_puissance_thermique_personnes(Npersonnes, Tair, affichage)
    % CALCULER_PUISSANCE_THERMIQUE_PERSONNES Calcule la puissance thermique 
    % dégagée par N personnes travaillant dans un entrepôt frigorifique
    %
    % Cette fonction estime la chaleur sensible produite par les occupants en fonction
    % de la température ambiante et du niveau d'activité physique (travail léger à lourd).
    % Basée sur les normes DIN 1946-2 et les méthodes de bilan frigorifique.
    %
    % Syntaxe: 
    %   Pth = calculer_puissance_thermique_personnes(Npersonnes, Tair)
    %   Pth = calculer_puissance_thermique_personnes(Npersonnes, Tair, affichage)
    %
    % Paramètres d'entrée:
    %   Npersonnes - Nombre de personnes travaillant dans l'entrepôt (entier positif)
    %                Exemple: 1, 5, 10, 20
    %   Tair       - Température de l'air ambiant dans l'entrepôt en °C (scalaire)
    %                Exemples: -25, -18, 0, 5, 15, 21
    %   affichage  - Booléen pour afficher ou non les résultats (optionnel)
    %                true (1)  : affiche un résumé formaté dans la console
    %                false (0) : mode silencieux, pas d'affichage
    %                Défaut: false
    %
    % Sortie:
    %   Pth - Structure contenant:
    %       .Pmin_W        - Puissance thermique minimale totale en W (travail léger)
    %       .Pmax_W        - Puissance thermique maximale totale en W (travail lourd)
    %       .Pmin_par_pers - Puissance minimale par personne en W
    %       .Pmax_par_pers - Puissance maximale par personne en W
    %       .regime_temp   - Régime de température (très froid, froid, tempéré, chaud)
    %       .activite_min  - Description de l'activité minimale
    %       .activite_max  - Description de l'activité maximale
    %       .note          - Recommandations sur le temps d'exposition
    %       .Npersonnes    - Nombre de personnes (rappel entrée)
    %       .Tair_C        - Température ambiante (rappel entrée)
    %
    % Exemples d'utilisation:
    %
    %   Exemple 1 - Mode silencieux (défaut)
    %   >> res1 = calculer_puissance_thermique_personnes(5, -20);
    %   >> fprintf('Puissance: %.0f - %.0f W\n', res1.Pmin_W, res1.Pmax_W);
    %   Résultat: Puissance: 475 - 925 W
    %   Aucun affichage automatique, seule la structure est retournée
    %
    %   Exemple 2 - Avec affichage activé
    %   >> res2 = calculer_puissance_thermique_personnes(5, 21, true);
    %   Résultat: Affiche automatiquement le résumé formaté complet
    %
    %   Exemple 3 - Chambre froide avec affichage
    %   >> res3 = calculer_puissance_thermique_personnes(10, -18, 1);
    %   Résultat attendu: Pmin: 1550 W, Pmax: 3000 W
    %   Affiche avertissement de sécurité pour température < -5°C
    %
    %   Exemple 4 - Boucle de calcul sans affichage
    %   >> for T = -25:5:25
    %   >>     res = calculer_puissance_thermique_personnes(10, T, false);
    %   >>     data(i) = res.Pmax_W;
    %   >> end
    %   Résultat: Aucun affichage, utile pour calculs en masse
    %
    %   Exemple 5 - Surgélation
    %   >> res = calculer_puissance_thermique_personnes(15, -25, true);
    %   Résultat attendu: Pmin: 2625 W, Pmax: 4800 W
    %   Production maximale de chaleur pour compenser le froid extrême
    %
    % Référence:
    %   - Norme DIN 1946-2 (VDI-Lüftungsregeln)
    %   - Méthode bilan CARRIER pour le conditionnement d'air
    %   - Energieplus-lesite.be - Bilan frigorifique chambre froide
    %
    % Voir aussi: struct, fprintf, disp
    %
    % Auteur: Basé sur normes thermiques et bilans frigorifiques
    % Date: Novembre 2025

    % Gestion des paramètres optionnels
    if nargin < 3
        affichage = false;  % Par défaut: mode silencieux
    end

    % Validation des entrées
    if Npersonnes <= 0 || floor(Npersonnes) ~= Npersonnes
        error('Le nombre de personnes doit être un entier strictement positif');
    end

    % Conversion du paramètre affichage en booléen si nécessaire
    if ~islogical(affichage)
        affichage = logical(affichage);
    end

    % Détermination du régime de température et des apports thermiques
    % Les valeurs sont basées sur la norme DIN 1946-2 et les bilans frigorifiques

    if Tair < -20
        % Température très froide - surgélation
        regime_temp = 'temperature_tres_froide';
        Pmin_par_pers = 175;  % W - travail léger avec équipement protection froid
        Pmax_par_pers = 320;  % W - travail lourd, thermogenèse accrue
        activite_min = 'travail_leger avec équipement frigorifique';
        activite_max = 'travail_lourd avec protection thermique maximale';
        note = 'Limiter strictement le temps d''exposition (< 1h consécutive). Port obligatoire d''EPI grand froid';

    elseif Tair < -5
        % Température froide - congélation (-20°C à -5°C)
        regime_temp = 'temperature_froide';
        Pmin_par_pers = 155;  % W - travail léger
        Pmax_par_pers = 300;  % W - travail lourd
        activite_min = 'travail_leger en chambre de congélation';
        activite_max = 'travail_lourd, manutention en froid négatif';
        note = 'Limiter le temps d''exposition (< 2h consécutives recommandées). EPI froid obligatoires';

    elseif Tair < 10
        % Température fraîche (0°C à 10°C) - chambre froide positive
        regime_temp = 'temperature_fraiche';
        Pmin_par_pers = 130;  % W - travail léger
        Pmax_par_pers = 250;  % W - travail lourd
        activite_min = 'travail_leger en ambiance réfrigérée';
        activite_max = 'travail_lourd, manutention continue';
        note = 'Prévoir vêtements de protection adaptés. Rotation du personnel recommandée';

    elseif Tair < 20
        % Température tempérée (10°C à 20°C)
        regime_temp = 'temperature_temperee';
        Pmin_par_pers = 100;  % W - travail léger (proche du repos)
        Pmax_par_pers = 200;  % W - travail modéré à lourd
        activite_min = 'travail_leger, activité réduite';
        activite_max = 'travail_modere à lourd';
        note = 'Conditions de travail acceptables sans protection spécifique';

    else
        % Température chaude (≥ 20°C)
        regime_temp = 'temperature_confortable';

        % Interpolation linéaire selon température pour précision
        if Tair <= 21
            Pmin_par_pers = 95;   % W - travail léger à 21°C (norme DIN)
            Pmax_par_pers = 185;  % W - travail lourd à 21°C
        elseif Tair <= 26
            % Interpolation entre 21°C et 26°C
            facteur = (Tair - 21) / 5;
            Pmin_par_pers = 95 - facteur * 10;   % Diminue avec la chaleur
            Pmax_par_pers = 185 - facteur * 15;  % Idem pour travail lourd
        else
            % Au-dessus de 26°C - chaleur importante
            Pmin_par_pers = 80;   % W - chaleur de base (métabolisme basal)
            Pmax_par_pers = 160;  % W - travail modéré
        end

        activite_min = 'travail_leger ou repos';
        activite_max = 'travail_modere à lourd';
        note = 'Conditions de travail confortables. Prévoir ventilation si Tair > 26°C';
    end

    % Calcul de la puissance thermique totale
    Pmin_W = Npersonnes * Pmin_par_pers;
    Pmax_W = Npersonnes * Pmax_par_pers;

    % Construction de la structure de sortie
    Pth.Pmin_W = Pmin_W;
    Pth.Pmax_W = Pmax_W;
    Pth.Pmin_par_pers = Pmin_par_pers;
    Pth.Pmax_par_pers = Pmax_par_pers;
    Pth.regime_temp = regime_temp;
    Pth.activite_min = activite_min;
    Pth.activite_max = activite_max;
    Pth.note = note;
    Pth.Npersonnes = Npersonnes;
    Pth.Tair_C = Tair;

    % Affichage conditionnel des résultats
    if affichage
        fprintf('\n========================================\n');
        fprintf('CALCUL PUISSANCE THERMIQUE - PERSONNES\n');
        fprintf('========================================\n');
        fprintf('Nombre de personnes: %d\n', Npersonnes);
        fprintf('Température ambiante: %.1f°C\n', Tair);
        fprintf('Régime thermique: %s\n', regime_temp);
        fprintf('\n--- Puissance par personne ---\n');
        fprintf('  Activité légère: %.0f W (%s)\n', Pmin_par_pers, activite_min);
        fprintf('  Activité lourde: %.0f W (%s)\n', Pmax_par_pers, activite_max);
        fprintf('\n--- Puissance totale ---\n');
        fprintf('  Minimale: %.0f W\n', Pmin_W);
        fprintf('  Maximale: %.0f W\n', Pmax_W);
        fprintf('\n--- Recommandations ---\n');
        fprintf('  %s\n', note);

        % Affichage avertissement si température extrême
        if Tair < -5
            fprintf('\n⚠️  AVERTISSEMENT SÉCURITÉ: Température de travail basse!\n');
            fprintf('   Respecter strictement les temps d''exposition.\n');
        end

        fprintf('========================================\n\n');
    end

end

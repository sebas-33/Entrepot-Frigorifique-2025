function Pecl = calculer_puissance_eclairage(surface_m2, qualite_eclairage, affichage)
    % CALCULER_PUISSANCE_ECLAIRAGE Calcule la puissance thermique produite par
    % l'éclairage dans un entrepôt frigorifique
    %
    % Cette fonction estime l'apport thermique de l'éclairage en fonction de la surface
    % au sol et de la qualité/technologie d'éclairage (halogène, sodium, LED standard, LED haute performance).
    % Basée sur les méthodes de bilan frigorifique et normes d'éclairage pour chambres froides.
    %
    % Syntaxe: 
    %   Pecl = calculer_puissance_eclairage(surface_m2, qualite_eclairage)
    %   Pecl = calculer_puissance_eclairage(surface_m2, qualite_eclairage, affichage)
    %
    % Paramètres d'entrée:
    %   surface_m2         - Surface au sol de l'entrepôt en m² (scalaire positif)
    %                        Exemple: 50, 200, 1000, 2000
    %   qualite_eclairage  - Type/qualité de l'éclairage (chaîne de caractères)
    %                        Options: 'halogene', 'sodium', 'led_standard', 'led_haute_performance'
    %                        Défaut: 'led_standard'
    %   affichage          - Booléen pour afficher ou non les résultats (optionnel)
    %                        true (1)  : affiche un résumé formaté dans la console
    %                        false (0) : mode silencieux, pas d'affichage
    %                        Défaut: false
    %
    % Sortie:
    %   Pecl - Structure contenant:
    %       .Pmin_W            - Puissance thermique minimale totale en W (éclairage réduit)
    %       .Pmax_W            - Puissance thermique maximale totale en W (éclairage plein)
    %       .puissance_W_m2    - Puissance par m² en W/m² (valeur nominale)
    %       .technologie       - Type d'éclairage utilisé
    %       .efficacite        - Niveau d'efficacité énergétique
    %       .note              - Recommandations techniques
    %       .surface_m2        - Surface au sol (rappel entrée)
    %       .eclairement_lux   - Niveau d'éclairement obtenu en lux
    %
    % Exemples d'utilisation:
    %
    %   Exemple 1 - Petite chambre froide LED standard
    %   >> res1 = calculer_puissance_eclairage(50, 'led_standard');
    %   >> fprintf('Puissance éclairage: %.0f W\n', res1.Pmax_W);
    %   Résultat: Puissance éclairage: 350 W
    %   (7 W/m² × 50 m²)
    %
    %   Exemple 2 - Grand entrepôt avec affichage
    %   >> res2 = calculer_puissance_eclairage(1000, 'led_haute_performance', true);
    %   Résultat: Affiche résumé complet
    %   Puissance min: 2500 W, Puissance max: 5000 W
    %   (5 W/m² pour LED haute performance)
    %
    %   Exemple 3 - Ancien système halogène à remplacer
    %   >> res3 = calculer_puissance_eclairage(200, 'halogene', true);
    %   Résultat attendu: Pmax = 4000 W (20 W/m²)
    %   Note: Forte dissipation thermique, passage aux LED recommandé
    %
    %   Exemple 4 - Comparaison technologies pour 500 m²
    %   >> technologies = {'halogene', 'sodium', 'led_standard', 'led_haute_performance'};
    %   >> for i = 1:length(technologies)
    %   >>     res = calculer_puissance_eclairage(500, technologies{i}, false);
    %   >>     fprintf('%s: %.0f W\n', technologies{i}, res.Pmax_W);
    %   >> end
    %   Résultat: Compare les apports thermiques des différentes technologies
    %
    %   Exemple 5 - Calcul pour bilan frigorifique
    %   >> S = 300;  % Surface entrepôt
    %   >> res = calculer_puissance_eclairage(S, 'led_standard');
    %   >> temps_eclairage_h = 16;  % 16h/jour
    %   >> Q_eclairage_kWh = res.Pmax_W * temps_eclairage_h / 1000;
    %   >> fprintf('Apport thermique journalier: %.1f kWh\n', Q_eclairage_kWh);
    %   Résultat: Calcul du poste Q6 dans le bilan frigorifique
    %
    % Référence:
    %   - Energieplus-lesite.be - Bilan frigorifique chambre froide
    %   - Norme éclairage chambres froides: 125-250 lux
    %   - Valeurs typiques: 5-20 W/m² selon technologie
    %
    % Voir aussi: calculer_puissance_thermique_personnes, struct, fprintf
    %
    % Auteur: Basé sur normes éclairage et bilans frigorifiques
    % Date: Novembre 2025

    % Gestion des paramètres optionnels
    if nargin < 3
        affichage = false;  % Par défaut: mode silencieux
    end

    if nargin < 2
        qualite_eclairage = 'led_standard';  % Par défaut: LED standard
    end

    % Validation des entrées
    if surface_m2 <= 0
        error('La surface doit être strictement positive (> 0 m²)');
    end

    % Conversion du paramètre affichage en booléen si nécessaire
    if ~islogical(affichage)
        affichage = logical(affichage);
    end

    % Détermination des caractéristiques selon la technologie d'éclairage
    % Valeurs basées sur les bilans frigorifiques et pratiques industrielles

    switch lower(qualite_eclairage)
        case 'halogene'
            % Ancien système - forte dissipation thermique
            technologie = 'Halogène';
            puissance_W_m2 = 20;  % W/m² - forte puissance, faible efficacité
            facteur_min = 0.6;    % 60% en mode réduit
            efficacite = 'faible';
            eclairement_lux = 200;  % Niveau d'éclairement atteint
            note = 'Forte dissipation thermique. Passage aux LED fortement recommandé pour économies d''énergie';

        case 'sodium'
            % Système sodium - luminosité jaune, efficacité moyenne
            technologie = 'Sodium haute pression';
            puissance_W_m2 = 14;  % W/m² - meilleure efficacité que halogène
            facteur_min = 0.5;    % 50% en mode réduit
            efficacite = 'moyenne';
            eclairement_lux = 180;
            note = 'Lumière jaune peu confortable. Maintenance fréquente (remplacement tous les 6 mois)';

        case 'led_standard'
            % LED standard - bon compromis
            technologie = 'LED standard';
            puissance_W_m2 = 7;   % W/m² - bonne efficacité énergétique
            facteur_min = 0.4;    % 40% en mode réduit
            efficacite = 'bonne';
            eclairement_lux = 150;
            note = 'Bon compromis performance/coût. Faible dissipation thermique. Durée de vie élevée';

        case 'led_haute_performance'
            % LED haute performance - meilleure efficacité
            technologie = 'LED haute performance';
            puissance_W_m2 = 5;   % W/m² - très haute efficacité
            facteur_min = 0.5;    % 50% en mode réduit (meilleure gradation)
            efficacite = 'excellente';
            eclairement_lux = 200;
            note = 'Efficacité maximale. Dissipation thermique minimale. Durabilité optimale en froid';

        otherwise
            % Valeur par défaut si technologie non reconnue
            warning('Technologie "%s" non reconnue. Utilisation de "led_standard".', qualite_eclairage);
            technologie = 'LED standard';
            puissance_W_m2 = 7;
            facteur_min = 0.4;
            efficacite = 'bonne';
            eclairement_lux = 150;
            note = 'Bon compromis performance/coût. Faible dissipation thermique';
            qualite_eclairage = 'led_standard';
    end

    % Calcul de la puissance thermique
    % Puissance maximale: éclairage à plein régime (100%)
    Pmax_W = surface_m2 * puissance_W_m2;

    % Puissance minimale: éclairage réduit (mode économie, présence limitée)
    Pmin_W = surface_m2 * puissance_W_m2 * facteur_min;

    % Construction de la structure de sortie
    Pecl.Pmin_W = Pmin_W;
    Pecl.Pmax_W = Pmax_W;
    Pecl.puissance_W_m2 = puissance_W_m2;
    Pecl.technologie = technologie;
    Pecl.efficacite = efficacite;
    Pecl.note = note;
    Pecl.surface_m2 = surface_m2;
    Pecl.eclairement_lux = eclairement_lux;

    % Affichage conditionnel des résultats
    if affichage
        fprintf('\n========================================\n');
        fprintf('CALCUL PUISSANCE THERMIQUE - ÉCLAIRAGE\n');
        fprintf('========================================\n');
        fprintf('Surface de l''entrepôt: %.0f m²\n', surface_m2);
        fprintf('Technologie: %s\n', technologie);
        fprintf('Efficacité énergétique: %s\n', efficacite);
        fprintf('\n--- Caractéristiques d''éclairage ---\n');
        fprintf('  Puissance installée: %.1f W/m²\n', puissance_W_m2);
        fprintf('  Éclairement nominal: %.0f lux\n', eclairement_lux);
        fprintf('\n--- Puissance thermique dégagée ---\n');
        fprintf('  Mode réduit (%.0f%%): %.0f W\n', facteur_min*100, Pmin_W);
        fprintf('  Plein régime (100%%): %.0f W\n', Pmax_W);
        fprintf('\n--- Recommandations ---\n');
        fprintf('  %s\n', note);

        % Affichage recommandation si technologie obsolète
        if strcmp(qualite_eclairage, 'halogene') || strcmp(qualite_eclairage, 'sodium')
            fprintf('\n💡 RECOMMANDATION: Migration vers LED conseillée\n');
            economies_W = Pmax_W - (surface_m2 * 5);  % Comparaison avec LED haute perf
            fprintf('   Économie potentielle: %.0f W (%.0f%%)\n', ...
                economies_W, (economies_W/Pmax_W)*100);
        end

        fprintf('========================================\n\n');
    end

end

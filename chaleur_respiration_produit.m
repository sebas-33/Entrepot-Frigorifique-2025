function [Q_respir_W, q_specifique_kJkg24h, erreur] = chaleur_respiration_produit(type_produit, masse_kg, temperature_C, affichage)
% CHALEUR_RESPIRATION_PRODUIT Calcule la chaleur de respiration des produits vivants
%
% Basé sur le Nouveau Pohlmann - Données de chaleur métabolique
% La respiration est un processus biochimique qui dégage de la chaleur.
%
% Syntaxe:
%   [Q_respir_W, q_specifique_kJkg24h, erreur] = chaleur_respiration_produit(type_produit, masse_kg, temperature_C, affichage)
%
% Entrées:
%   type_produit   - Nom du produit (chaîne de caractères)
%                    Ex: 'pomme', 'poire', 'tomate', 'carotte', etc.
%   masse_kg       - Masse totale du produit [kg]
%   temperature_C  - Température de stockage [°C]
%   affichage      - Booléen pour afficher les résultats (défaut: false)
%
% Sorties:
%   Q_respir_W             - Puissance thermique de respiration [W]
%   q_specifique_kJkg24h   - Chaleur spécifique [kJ/kg/24h]
%   erreur                 - 0=ok, 1=produit inconnu, 2=masse invalide, 3=temp invalide
%
% Exemples:
%   % 100 tonnes de pommes à 1°C
%   [Q, q, err] = chaleur_respiration_produit('pomme', 100000, 1, true);
%
%   % Mode silencieux
%   [Q, q, err] = chaleur_respiration_produit('tomate', 5000, 10, false);
%
% Source: Nouveau Pohlmann - Tableau des chaleurs de respiration
% Date: Novembre 2025

    % Gestion des paramètres par défaut
    if nargin < 4
        affichage = false;
    end
    
    % Initialisation
    erreur = 0;
    Q_respir_W = 0;
    q_specifique_kJkg24h = 0;
    
    % Validation des entrées
    if ~isnumeric(masse_kg) || masse_kg <= 0
        erreur = 2;
        if affichage
            warning('Masse invalide. Doit être > 0 kg');
        end
        return;
    end
    
    if ~isnumeric(temperature_C) || temperature_C < -5 || temperature_C > 30
        erreur = 3;
        if affichage
            warning('Température invalide. Domaine: -5°C à 30°C');
        end
        return;
    end
    
    % BASE DE DONNÉES - Nouveau Pohlmann
    % Format: {nom, q_5C [W/tonne], Q10, notes}
    % q_5C = chaleur de respiration à 5°C en W/tonne
    % Q10 = coefficient de température (typiquement 2.0-2.5 pour produits vivants)
    
    produits = {
        % FRUITS
        'pomme',              12,   2.2,  'Conservation longue durée';
        'poire',              14,   2.3,  'Sensible à l''éthylène';
        'banane',             45,   2.5,  'Climatérique, forte respiration';
        'orange',             10,   2.0,  'Agrume, respiration modérée';
        'citron',              8,   2.0,  'Agrume, bonne conservation';
        'raisin',              8,   2.1,  'Respiration faible';
        'fraise',             35,   2.4,  'Très périssable';
        'kiwi',               12,   2.2,  'Bonne conservation';
        'abricot',            25,   2.4,  'Climatérique';
        'peche',              22,   2.3,  'Climatérique';
        'prune',              18,   2.3,  'Climatérique';
        'melon',              20,   2.4,  'Climatérique';
        
        % LÉGUMES FEUILLES
        'laitue',             40,   2.5,  'Très périssable, forte respiration';
        'salade',             40,   2.5,  'Très périssable';
        'epinard',            45,   2.6,  'Très périssable';
        'chou',               15,   2.2,  'Bonne conservation';
        'endive',             20,   2.3,  'Conservation moyenne';
        
        % LÉGUMES FRUITS
        'tomate',             25,   2.4,  'Climatérique';
        'concombre',          18,   2.3,  'Sensible au froid';
        'poivron',            20,   2.3,  'Conservation moyenne';
        'aubergine',          22,   2.3,  'Sensible au froid';
        
        % LÉGUMES RACINES
        'carotte',             8,   2.0,  'Excellente conservation';
        'pomme_de_terre',      5,   2.0,  'Très bonne conservation';
        'oignon',              4,   1.9,  'Excellente conservation';
        'navet',              10,   2.1,  'Bonne conservation';
        'radis',              12,   2.2,  'Conservation limitée';
        
        % LÉGUMES DIVERS
        'haricot_vert',       30,   2.4,  'Périssable';
        'petit_pois',         35,   2.5,  'Très périssable';
        'mais_doux',          28,   2.4,  'Périssable';
        'celeri',             18,   2.3,  'Conservation moyenne';
        
        % VIANDES (respiration résiduelle enzymes)
        'boeuf',               2,   1.5,  'Maturation enzymatique';
        'porc',                2,   1.5,  'Maturation enzymatique';
        'agneau',              2,   1.5,  'Maturation enzymatique';
        'volaille',            3,   1.6,  'Plus sensible';
        
        % POISSONS (respiration résiduelle + bactérienne)
        'cabillaud',           5,   1.8,  'Très périssable';
        'saumon',              5,   1.8,  'Très périssable';
        'sardine',             6,   1.9,  'Extrêmement périssable';
        'colin',               5,   1.8,  'Très périssable';
        'turbot',              5,   1.8,  'Très périssable';
    };
    
    % Recherche du produit (insensible à la casse)
    produit_lower = lower(strtrim(type_produit));
    idx = find(strcmpi(produit_lower, produits(:,1)), 1);
    
    if isempty(idx)
        erreur = 1;
        if affichage
            warning('Produit "%s" non trouvé dans la base de données', type_produit);
            fprintf('Produits disponibles:\n');
            for i = 1:size(produits, 1)
                fprintf('  - %s\n', produits{i,1});
            end
        end
        return;
    end
    
    % Extraction des données
    nom_produit = produits{idx, 1};
    q_5C_W_tonne = produits{idx, 2};  % W/tonne à 5°C
    Q10 = produits{idx, 3};
    notes = produits{idx, 4};
    
    % Température de référence
    T_ref = 5;  % °C
    
    % Calcul du facteur de correction Q10
    % Q10 = rapport des vitesses de respiration pour 10°C d'écart
    % q(T) = q(T_ref) × Q10^((T - T_ref)/10)
    facteur_temp = Q10^((temperature_C - T_ref) / 10);
    
    % Chaleur de respiration à la température donnée
    q_T_W_tonne = q_5C_W_tonne * facteur_temp;  % W/tonne
    
    % Conversion en kJ/kg/24h pour compatibilité
    % 1 W/tonne = 1 W/1000kg = 0.001 W/kg
    % 1 W = 1 J/s = 86400 J/jour = 86.4 kJ/jour
    q_specifique_kJkg24h = q_T_W_tonne * 0.001 * 86.4;  % kJ/kg/24h
    
    % Puissance totale en W
    Q_respir_W = q_T_W_tonne * (masse_kg / 1000);  % W
    
    % Affichage
    if affichage
        fprintf('\n========================================================\n');
        fprintf('CHALEUR DE RESPIRATION - %s\n', upper(nom_produit));
        fprintf('========================================================\n');
        fprintf('Masse stockée           : %.0f kg (%.1f tonnes)\n', masse_kg, masse_kg/1000);
        fprintf('Température de stockage : %.1f°C\n', temperature_C);
        fprintf('Notes                   : %s\n', notes);
        fprintf('\n--- DONNÉES DE RÉFÉRENCE (5°C) ---\n');
        fprintf('  Chaleur spécifique    : %.1f W/tonne\n', q_5C_W_tonne);
        fprintf('  Coefficient Q10       : %.2f\n', Q10);
        fprintf('\n--- CORRECTION TEMPÉRATURE ---\n');
        fprintf('  Facteur de correction : %.3f\n', facteur_temp);
        fprintf('  Chaleur à %.1f°C       : %.1f W/tonne\n', temperature_C, q_T_W_tonne);
        fprintf('                         : %.2f kJ/kg/24h\n', q_specifique_kJkg24h);
        fprintf('\n--- PUISSANCE THERMIQUE TOTALE ---\n');
        fprintf('  Q_respiration         : %.0f W\n', Q_respir_W);
        fprintf('                         : %.2f kW\n', Q_respir_W/1000);
        fprintf('\n  Pour dimensionnement  : %.1f W/tonne\n', Q_respir_W/(masse_kg/1000));
        fprintf('========================================================\n\n');
        
        % Recommandations selon l'intensité
        if q_T_W_tonne > 30
            fprintf('⚠️  ATTENTION: Respiration très intense!\n');
            fprintf('   - Ventilation forcée recommandée\n');
            fprintf('   - Contrôle strict de la température\n');
            fprintf('   - Durée de stockage limitée\n\n');
        elseif q_T_W_tonne > 15
            fprintf('ℹ️  Respiration modérée à forte\n');
            fprintf('   - Bonne ventilation nécessaire\n');
            fprintf('   - Surveiller la qualité régulièrement\n\n');
        else
            fprintf('✓  Respiration faible - Bonne conservation\n\n');
        end
    end
    
end
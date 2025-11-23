function [compresseurs_selectionnes] = selectionner_compresseur_bitzer(fluide, puissance_compression_kW, tolerance)
% SELECTIONNER_COMPRESSEUR_BITZER Sélectionne un ou plusieurs compresseurs Bitzer
%
% Entrées:
%   fluide - Type de fluide frigorigène (ex: 'R134a', 'R404A', 'R410A', 'R290', etc.)
%   puissance_compression_kW - Puissance de compression requise en kW
%   tolerance - Tolérance de sélection en % (optionnel, défaut = 20%)
%
% Sortie:
%   compresseurs_selectionnes - Structure contenant les informations des compresseurs
%
% Exemple:
%   comp = selectionner_compresseur_bitzer('R134a', 15, 15);

    % Valeur par défaut de la tolérance
    if nargin < 3
        tolerance = 20; % 20% par défaut
    end
    
    % Base de données des compresseurs ECOLINE (pages 24-28 du catalogue)
    compresseurs_db = create_compressor_database();
    
    % Filtrer par fluide frigorigène
    comp_fluide = filter_by_refrigerant(compresseurs_db, fluide);
    
    if isempty(comp_fluide)
        warning('Aucun compresseur trouvé pour le fluide %s', fluide);
        compresseurs_selectionnes = [];
        return;
    end
    
    % Calculer les limites de puissance
    P_min = puissance_compression_kW * (1 - tolerance/100);
    P_max = puissance_compression_kW * (1 + tolerance/100);
    
    % Filtrer par puissance
    indices_valides = find([comp_fluide.puissance_max_kW] >= P_min & ...
                           [comp_fluide.puissance_max_kW] <= P_max);
    
    if isempty(indices_valides)
        warning('Aucun compresseur dans la plage de puissance %.1f - %.1f kW', P_min, P_max);
        % Trouver le compresseur le plus proche
        [~, idx_proche] = min(abs([comp_fluide.puissance_max_kW] - puissance_compression_kW));
        compresseurs_selectionnes = comp_fluide(idx_proche);
        fprintf('Compresseur le plus proche: %s (%.1f kW)\n', ...
                compresseurs_selectionnes(1).modele, compresseurs_selectionnes(1).puissance_max_kW);
    else
        compresseurs_selectionnes = comp_fluide(indices_valides);
    end
    
    % Affichage des résultats
    afficher_resultats(compresseurs_selectionnes, fluide, puissance_compression_kW);
end

function db = create_compressor_database()
    % Création de la base de données des compresseurs ECOLINE
    % Données extraites des pages 24-28 du catalogue
    
    % Initialisation avec le premier élément
    db = create_comp('2KES-05Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            2, 4.06, 1.5, 46, 47, 1.0, 'BSE32', 1, 1, [273 148 273], 1870);
    
    % Ajout des autres compresseurs
    db(end+1) = create_comp('2JES-07Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            2, 5.21, 1.9, 47, 47, 1.0, 'BSE32', 1, 1, [273 148 273], 2390);
    
    % Housing size 2
    db(end+1) = create_comp('2EES-2Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            2, 11.4, 3.3, 74, 77, 1.5, 'BSE32', 2, 2, [348 179 344], 5760);
    db(end+1) = create_comp('2EES-3Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            2, 11.4, 3.8, 77, 77, 1.5, 'BSE32', 2, 2, [348 179 344], 5760);
    
    % Housing size 3 - 4 cylindres
    db(end+1) = create_comp('4FES-3Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            4, 18.1, 5.3, 90, 95, 2.0, 'BSE32', 3, 1, [436 309 348], 8980);
    db(end+1) = create_comp('4FES-5Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            4, 18.1, 5.8, 95, 95, 2.0, 'BSE32', 3, 2, [436 309 348], 8980);
    db(end+1) = create_comp('4EES-4Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            4, 22.7, 6.9, 93, 95, 2.0, 'BSE32', 3, 1, [436 309 352], 11450);
    db(end+1) = create_comp('4EES-6Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            4, 22.7, 7.6, 95, 95, 2.0, 'BSE32', 3, 2, [436 309 352], 11450);
    db(end+1) = create_comp('4DES-5Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            4, 26.8, 8.1, 94, 100, 2.0, 'BSE32', 3, 1, [436 309 352], 13220);
    db(end+1) = create_comp('4DES-7Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            4, 26.8, 8.9, 100, 100, 2.0, 'BSE32', 3, 2, [436 309 352], 13220);
    
    % Housing size 4
    db(end+1) = create_comp('4VES-7Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            4, 34.7, 11, 142, 139, 2.6, 'BSE32', 4, 2, [634 303 385], 17470);
    db(end+1) = create_comp('4VES-10Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            4, 34.7, 12, 149, 146, 2.6, 'BSE32', 4, 2, [634 303 385], 17470);
    db(end+1) = create_comp('4NES-14Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            4, 56.2, 17, 147, 147, 2.6, 'BSE32', 4, 1, [634 303 385], 28800);
    db(end+1) = create_comp('4NES-20Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            4, 56.2, 19, 148, 147, 2.6, 'BSE32', 4, 2, [634 303 385], 28800);
    
    % Housing size 5
    db(end+1) = create_comp('4JE-15Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            4, 63.5, 19, 147, 145, 4.0, 'BSE32', 5, 1, [686 453 445], 32300);
    db(end+1) = create_comp('4JE-22Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            4, 63.5, 21, 156, 153, 4.0, 'BSE32', 5, 2, [686 453 445], 32300);
    db(end+1) = create_comp('4FE-28Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            4, 101.8, 31, 159, 157, 4.5, 'BSE32', 5, 1, [735 453 445], 52600);
    db(end+1) = create_comp('4FE-35Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            4, 101.8, 35, 159, 157, 4.5, 'BSE32', 5, 2, [735 453 445], 52600);
    
    % Housing size 6
    db(end+1) = create_comp('6JE-25Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            6, 95.3, 27, 192, 192, 4.75, 'BSE32', 6, 1, [765 502 439], 49200);
    db(end+1) = create_comp('6FE-44Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            6, 151.6, 46, 207, 207, 4.75, 'BSE32', 6, 1, [796 502 439], 77400);
    db(end+1) = create_comp('6FE-50Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            6, 151.6, 51, 207, 207, 4.75, 'BSE32', 6, 2, [796 502 439], 77400);
    
    % Housing size 8
    db(end+1) = create_comp('8GE-50Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            8, 185, 51, 234, 244, 5.0, 'BSE32', 8, 1, [886 485 538], 89600);
    db(end+1) = create_comp('8FE-70Y', 'ECOLINE', {'R1234yf', 'R513A', 'R450A', 'R134a', 'R454C', 'R448A', 'R449A', 'R404A', 'R507A', 'R407A', 'R407C', 'R22'}, ...
                            8, 221, 78, 246, 363, 5.0, 'BSE32', 8, 2, [902 485 538], 105000);
    
    % Compresseurs OCTAGON pour R410A et R32
    db(end+1) = create_comp('4FDC-5Y', 'OCTAGON', {'R410A', 'R32'}, ...
                            4, 12.4, 6.4, 105, 107, 2.0, 'BSE55', 3, 1, [464 312 373], 13150);
    db(end+1) = create_comp('4NDC-20Y', 'OCTAGON', {'R410A', 'R32'}, ...
                            4, 46.9, 23.2, 180, 181, 2.6, 'BSE55', 4, 1, [633 304 385], 52200);
    
    % Compresseurs pour A3 (R290, R1270)
    db(end+1) = create_comp('2KESP-05Z', 'ECOLINE-A3', {'R290', 'R1270'}, ...
                            2, 4.06, 1.5, 46, 47, 1.0, 'BSG68K', 1, 1, [273 148 273], 2710);
    db(end+1) = create_comp('4FESP-3Z', 'ECOLINE-A3', {'R290', 'R1270'}, ...
                            4, 18.1, 5.3, 90, 95, 2.0, 'BSG68K', 3, 1, [436 309 348], 30400);
    db(end+1) = create_comp('6FEP-50Z', 'ECOLINE-A3', {'R290', 'R1270'}, ...
                            6, 151.6, 51, 207, 207, 4.75, 'BSG68K', 6, 2, [796 502 439], 154100);
end

function comp = create_comp(modele, serie, fluides, nb_cyl, depl, P_max, I_max, I_nom, poids, huile, taille, version, dims, cap_frigo)
    comp.modele = modele;
    comp.serie = serie;
    comp.fluides = fluides;
    comp.nb_cylindres = nb_cyl;
    comp.deplacement_m3h = depl;
    comp.puissance_max_kW = P_max;
    comp.courant_max_A = I_max;
    comp.courant_nominal_A = I_nom;
    comp.poids_kg = poids;
    comp.type_huile = huile;
    comp.taille_carter = taille;
    comp.version_moteur = version;
    comp.dimensions_mm = struct('longueur', dims(1), 'largeur', dims(2), 'hauteur', dims(3));
    comp.capacite_frigorifique_W = cap_frigo;
end

function comp_filtres = filter_by_refrigerant(db, fluide)
    comp_filtres = [];
    for i = 1:length(db)
        if any(strcmp(db(i).fluides, fluide))
            comp_filtres = [comp_filtres; db(i)];
        end
    end
end

function afficher_resultats(comps, fluide, P_req)
    fprintf('\n=== RÉSULTATS DE SÉLECTION ===\n');
    fprintf('Fluide frigorigène: %s\n', fluide);
    fprintf('Puissance requise: %.1f kW\n', P_req);
    fprintf('Nombre de compresseurs trouvés: %d\n\n', length(comps));
    
    for i = 1:length(comps)
        fprintf('--- Compresseur #%d ---\n', i);
        fprintf('Modèle: %s (%s)\n', comps(i).modele, comps(i).serie);
        fprintf('Nombre de cylindres: %d\n', comps(i).nb_cylindres);
        fprintf('Déplacement: %.1f m³/h\n', comps(i).deplacement_m3h);
        fprintf('Puissance maximale: %.1f kW\n', comps(i).puissance_max_kW);
        fprintf('Courant maximal: %.0f A\n', comps(i).courant_max_A);
        fprintf('Poids: %.0f kg\n', comps(i).poids_kg);
        fprintf('Type d''huile: %s\n', comps(i).type_huile);
        fprintf('Taille de carter: %d\n', comps(i).taille_carter);
        fprintf('Version moteur: %d\n', comps(i).version_moteur);
        fprintf('Dimensions (L x l x H): %d x %d x %d mm\n', ...
                comps(i).dimensions_mm.longueur, ...
                comps(i).dimensions_mm.largeur, ...
                comps(i).dimensions_mm.hauteur);
        fprintf('Capacité frigorifique: %.0f W\n', comps(i).capacite_frigorifique_W);
        fprintf('\n');
    end
end

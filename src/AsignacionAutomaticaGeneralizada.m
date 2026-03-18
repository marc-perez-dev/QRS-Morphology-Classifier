function mis_patrones_etiquetados = AsignacionAutomaticaGeneralizada(tipo_QRS, GT_labels)
% ASIGNACIONAUTOMATICAGENERALIZADA Asigna etiquetas a clusters basándose en la moda de la verdad de referencia.
%
%   mis_patrones_etiquetados = AsignacionAutomaticaGeneralizada(tipo_QRS, GT_labels)
%   
%   Entradas:
%       tipo_QRS: Vector con el ID de cluster para cada latido [N x 1].
%       GT_labels: Vector con las etiquetas reales (ej. 'N', 'V', 'L', 'R') [N x 1].
%
%   Salida:
%       mis_patrones_etiquetados: Vector con la etiqueta asignada a cada latido 
%                                 según el cluster al que pertenece.

% Preasignamos con el mismo tipo de datos y forma que la GT (N x 1)
% Usamos el primer elemento para asegurar el tipo (char, string, etc.)
mis_patrones_etiquetados = repmat(GT_labels(1), size(GT_labels));

% Iteramos sobre cada clúster único encontrado
clusters_unicos = unique(tipo_QRS);

for i = 1:length(clusters_unicos)
    id_cluster = clusters_unicos(i);
    mis_indices = (tipo_QRS == id_cluster);
    
    if ~any(mis_indices), continue; end
    
    % Obtenemos las etiquetas reales de los latidos de este clúster
    etiquetas_reales = GT_labels(mis_indices);
    
    % La etiqueta asignada al clúster es la más frecuente (moda)
    etiqueta_ganadora = mode(etiquetas_reales);
    
    % Asignamos la etiqueta ganadora a todos los miembros del clúster
    mis_patrones_etiquetados(mis_indices) = etiqueta_ganadora;
end

end

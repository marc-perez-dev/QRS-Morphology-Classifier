function mis_patrones_binario = AsignacionAutomatica(tipo_QRS, GT_binaria)
% ASIGNACIONAUTOMATICA Asigna etiquetas a clusters basándose en la mayoría de la verdad de referencia.
%
%   mis_patrones_binario = AsignacionAutomatica(tipo_QRS, GT_binaria)
%   
%   Entradas:
%       tipo_QRS: Vector con el ID de cluster para cada latido.
%       GT_binaria: Vector binario con la verdad de referencia (0=N, 1=V).
%
%   Salida:
%       mis_patrones_binario: Vector binario con la etiqueta asignada a cada latido.

mis_patrones_binario = zeros(size(GT_binaria));
for idx = 1:max(tipo_QRS)
    mis_indices = find(tipo_QRS == idx);
    if isempty(mis_indices), continue; end
    
    realidad_de_ese_grupo = GT_binaria(mis_indices);
    % Votación por mayoría: si más del 50% son V, el cluster se marca como V (1)
    if sum(realidad_de_ese_grupo) > length(realidad_de_ese_grupo) / 2
        mis_patrones_binario(mis_indices) = 1;
    end
end

end

%% Ejercicio 1
num_puntos = size(ECG.senyal,2);
duracion_registro = num_puntos / ECG.fs;
disp(['El registro dura ' num2str(duracion_registro) ' segundos'])
%% Ejercicio 2
t = (0:num_puntos-1) / ECG.fs;
instantes_tiempo_R = t(ECG.R);
disp('Los tres primeros picos R están en ')
instantes_tiempo_R(1:3)
%% Ejercicio 3
num_senyales = size(ECG.senyal,1);
disp(['Tenemos ' num2str(num_senyales) ' señales por registro'])
%% Ejercicio 4
tipos_unicos = unique(ECG.tipoQRS);
num_tipos_unicos = size(tipos_unicos,1);
disp(['Tenemos ' num2str(num_tipos_unicos) ' tipos de etiquetas correspondientes a morfología QRS'])
for i=1:num_tipos_unicos
    num = sum(ECG.tipoQRS==tipos_unicos(i));
    disp([num2str(num) ' de ' tipos_unicos(i)])
end
%% Ejercicio 5
indice_anomalia = find(ECG.tipoQRS=='A');
instante_tiempo_anomalia = t(indice_anomalia(1));
disp(['La primera anomalía se da a los ' num2str(round(instante_tiempo_anomalia,3)) ' segundos'])

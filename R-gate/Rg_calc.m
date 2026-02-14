% Скрипт расчета затворного резистора в соответствии со статьей ниже:
% https://power-e.ru/design/zatvornyj-rezistor-chast-1/
% Created by Vladimir Inshakov, Jan-2026

% Заполните таблицу transistors.csv параметрами тех транзисторов, для
% которых требуется рассчитать номинал затворного резистора. Описание
% параметров нижеследующее.

% -------------------------------------------------------------------------
% 'Vgs_th'      Типовое (номинальное) или среднее пороговое напряжение
%               отпирания [В] (см. datasheet)
% 'Crss'        Проходная ёмкость сток-затвор / коллектор-затвор [пФ]
%               (см. datasheet)
% 'Ciss'        Входная оценочная ёмкость [пФ] (см. datasheet)
% 'dUdt'        Скорость нарастания напряжения сток-исток [В/нс] (V_DS)
%               MOSFET или коллектор-эмиттер (V_CE) IGBT определяется
%               индивидуально из конкретной задачи или максимально допустимое
%               значение из datasheet, если есть.
% 'Qg'          Общий заряд затвора [нКл], указывается в паспорте
% 'Vgs_t'       Напряжение затвора при котором измерялся общий заряд
%               затвора Qg с резистором Rg (см. выше). Указывается в
%               datasheet в таблицах или по графику
% 'Vgs_miller'  Напряжение Миллера. См. на графике Vgs от Qg горизонтальную
%               зону в datasheet.
% 'Rg'          Внутреннее сопротивление затвора (Intrinsic gate
%               resistance). Если данных, нет, ставьте 0.
% 'Rg_t         Добавочное затворное сопротивление при тестовых испрытаниях,
%               рекомендованное производителем [Ом]. В datasheet указывается
%               в таблицах или тестовых испытаний или выбирается по графику
%               в зависимости от выбранного режима работы.
% -------------------------------------------------------------------------

% NOTE! Значение затворного резистора - это сумма всех сопротивлений (в том
% числе внутреннее сопротивление драйвера и паразитных).

% Параметры схемы
cir = struct(...
    "Vds_off", 220,...      % Среднеквадратичное (rms) напряжение [В], приложенное к закрытому силовому транзистору
    "Iload", 1.0...         % Среднеквадратичное (rms) значение тока нагрузки транзистора [A]
    );

% Параметры схемы и драйвера управления затворами
drv = struct(...
    "V_drv",[-4, 15],...    % Минимальное и амплитудное (верхнее) напряжение [В] управления затвором силового транзистора
    "Im_out",[1.8, 1.4],... % Мин., макс значения выходного импульсного тока [A] нижнего и верхнего плеча соответственно
    "Freq", 50E+3...        % Частота работы драйвера [Гц]
);
% -------------------------------------------------------------------------


fVppDrive = @(V) sum(abs(V), 'all');    % Функция вычисления максимального размаха напряжения на затворе
drv.Vpp = fVppDrive(drv.V_drv);
drv.Ri = drv.Vpp ./ drv.Im_out;     % Вычисление внутренних сопротивлений драйвера

disp("───────────────────── Summary ───────────────────────────");
fprintf("Полный размах управляющего напряжения затвора Vdrv = %.1f В\r\n", drv.Vpp);

% Загрузка CSV-данных транзисторов
ds = tabularTextDatastore('transistors.csv','TreatAsMissing','N/A','ReadSize','file','MissingValue',0);

while hasdata(ds)
    T = read(ds);

    % Вычисление максимальных сопротивлений (вектор)
    Rgmax = rowfun(@Rg_max, T, "InputVariables",["Vgs_th","Crss","dUdt", "Rg"],'OutputVariableNames',["Rg(max) [Ohms]"]);

    % Вычисление задержек
    t = rowfun(@tau_edge, T, "InputVariables",["Qg","Vgs_t","Rgt"],'OutputVariableNames',["FE-rise Experimentally [ns]"]);
end

close all;
disp([T.name, Rgmax, t]);
disp("Таблица 1. Значения максимального сопротивления резистора и длительности переднего фронта для измерения осциллографом..." + ...
    "по типовым испытаниям из datasheet (измерять при отключенной нагрузке).");


% Загрузка и отображение типового графика зависимости затворного резистора
load rgplotsdata.mat;               % Загрузка точек графиков выбора номинала резистора

% Отрисовка вспомогательных графиков
plot_RgSelectHelp(TauUp,TauDw,Rup,Rdw);
plot_PowerLossTheoreticalHelper(T,Rgmax,drv);


% Выбор затворного резистора
Rgate = input("Введине значение затворного резистора [Ом]: ");

% Вычиление параметров
TT = table2struct(T);
out = struct;
for i = 1:size(TT,1)
   out(i).Psw = powerSwLossTheoretical(drv,Rgate,TT(i).Rg,TT(i).Qg);
   out(i).Ig23 = GateCurrents(drv, Rgate, TT(i).Rg, TT(i).Vgs_th, TT(i).Vgs_miller);
   out(i).Ig_max = max(out(i).Ig23);
   out(i).t23 = time23Switching(cir.Vds_off, out(i).Ig23, TT(i).Ciss, TT(i).Crss, TT(i).Vgs_th, TT(i).Vgs_miller);
   out(i).t = sum(out(i).t23, 'all');
   out(i).Psw2 = powerDriverLoses(cir, out(i).t23, drv.Freq);
end

% Вывод таблицы суммарной информации
outT = struct2table(out);
disp(table(T.name, Rgmax.Variables, outT.Ig_max, outT.t, outT.Psw2, 'VariableNames',{...
    'Name','Rg (max) [Ohms]', 'Ig (peak) [A]', 'Rise Time [ns]', 'Drivering Losses [mW]'}));


function r = Rg_max(Vgs_th, Crss, dUdt, Rg)
% Вычисление максимального значения затворного резистора Rg по 2-й методике
% из статьи

     if dUdt <=0 || Crss <=0
         r = NaN;
         return;
     end
     r = Vgs_th / (Crss .* dUdt) * 1E+3 - Rg;
end


function t = tau_edge(Qg, Vgs_t, Rgt)
% Вычисление времени длительности нарастания переднего фронта при проверке
% осциллографом с условием open drain (open collector).
     
     t = Qg * Rgt / Vgs_t;  % задержка включения [нс]
end


function p = powerSwLossTheoretical(drv, Rgate, Rgi, Qg)
% Вычисление мощности рассеяния на переключение [мВт]

    Ridrv = drv.Vpp ./ drv.Im_out;    % Вычисление внутренних сопротивлений драйвера

    p_on = 0.5 * Ridrv(1,2) * drv.Vpp * Qg * drv.Freq / (Ridrv(1,2) + Rgate + Rgi) * 1E-6;
    p_off = 0.5 * Ridrv(1,1) * drv.Vpp * Qg * drv.Freq / (Ridrv(1,1) + Rgate + Rgi) * 1E-6;

    p = p_on + p_off;
end


function Ig23 = GateCurrents(drv, Rgate, Rgi, Vth, Vgsmil)
% Вычисление токов затвора в фазах 2 и 3 в момент заряда

    Rsum = Rgate + Rgi + min(drv.Ri);
    Ig23(1) = (drv.Vpp - 0.5*(Vgsmil + Vth)) / Rsum; % Ток затвора в фазе 2
    Ig23(2) = (drv.Vpp - Vgsmil) / Rsum; % Ток затвора в фазе 3
end


function t = time23Switching(Vds_off, Ig23, Ciss, Crss, Vth, Vgsmil)
% Вычисление задержек переключений фаз 2,3

    t(1) = Ciss * (Vgsmil - Vth) / Ig23(1) * 1E-3;
    t(2) = Crss * Vds_off / Ig23(2) * 1E-3;
end


function p = powerDriverLoses(cir, t23, freq)
% Расчет мощности потерь на переключение с учетом нагрузки и выходного
% напряжения транзистора
    
    p = 0.5 * cir.Vds_off * cir.Iload * freq * sum(t23, 'all') * 1E-6;
end


function plot_RgSelectHelp(TauUp, TauDw, Rup, Rdw)
% Отрисовка информативно-справочных графиков выбора номинала резистора

    ffn = "rgplots.fig";
    try
        openfig(ffn);
    catch Err
        warning('Cannot open figure filename %s.', ffn);

        % Отрисовка графиков заного из файла rgplotsdata.mat
        figure name RgSelectHelp;
        yyaxis left;
        plot(TauUp(:,1),TauUp(:,2),TauDw(:,1),TauDw(:,2),'-');
        xscale log;
        xlabel('Ik, [A]');
        ylabel('t, [µs]');
        grid on; hold on;
    
        yyaxis right;
        ylabel('R, [Ohm]');
        plot(Rup(:,1),Rup(:,2),Rdw(:,1),Rdw(:,2),'-');
        savefig(gcf, ffn);
    end
end


function plot_PowerLossTheoreticalHelper(T,Rgmax,drv)
% Отрисовка графиков зависимости рассеиваемой мощности переключения от затворного резистора

    figure name Rgate_vs_Ploss_Theoreticaly;
    hold on;
    myRgX = linspace(1,ceil(max(table2array(Rgmax))),50);
    
    % Перебор строк таблицы
    TT = table2struct(T);
    for i = 1:size(TT,1)
        Y = @(X) powerSwLossTheoretical(drv,X,TT(i).Rg,TT(i).Qg);
        plot(myRgX,arrayfun(Y,myRgX));
    end
    grid on; hold off;
    xlabel('Rgate, [Ohms]');
    ylabel('Switch Power Loss, [mW]');
    legend(table2cell(T(:,1)));
end




classdef CEcoreChoke < CFerriteChoke
    %CTorroidChoke Класс расчета E-образного сердечника
    %   Допустимый диапазон значений коэффициента заполнения обмотки K0 для кольцевого магнитопровода взят из источника:
    %   Гейтенко Е.Н. Источники вторичного электропитания. Схемотехника и расчет. Учебное пособие. — М.: СОЛОН-ПРЕСС, 2008. — 448 с. - 57 стр. 

    properties (Constant)
        K0_min = 0.19
        K0_max = 0.4
    end

    properties
        K0 = 0.205
        An = 1
        Kwl = 99
        coil_height = 1
        ln (1,1) double {mustBeReal}                 % Длинна среднего витка на каркасе в [мм]
        A (2,2) double {mustBePositive} = ones(2)    % Геометрические размеры сечений магнитопровода всблизи немагнитных зазоров и скраю для расчета корректирующего коэффийиента
    end

    properties (Hidden,SetAccess = private)
        An_cached = 0
    end

    methods

        function obj = CEcoreChoke(opts)
            %CEcoreChoke Construct an instance of this class
            arguments
                opts.?CFerriteChoke
            end

            obj.K0 = mean([obj.K0_min, obj.K0_max]);

            for prop = string(fieldnames(opts))'
                obj.(prop) = opts.(prop);
            end

        end

        function obj = set.K0(obj,val)
            mustBeBetween(val,obj.K0_min, obj.K0_max);
            obj.K0 = val;
        end

        % (вычисляется неверно)
        % function lgap = calcGapByK1K2(obj,s)
        %     % Функция вычисления немагнитного зазора через справочные
        %     % коэффициенты K1,K2
        % 
        %     arguments
        %         obj
        %         s (1,1) double {mustBeBetween(s,0.1,2.0)}
        %     end
        % 
        %     % mustBeBetween(obj.lgap,0.1,2.0);
        % 
        %     lgap = (obj.Al * obj.mue/(obj.mui * obj.K1))^(1/obj.K2) / 10;
        % end


        function cf_gap = Fc_gap(obj, lgap)
            % Вычисление корректирующего фактора прямоугольного
            % Ш-магнитопровода

            arguments (Input)
                obj
                lgap (1,1) double {mustBeNonnegative} = obj.lgap
            end

            arguments (Output)
                cf_gap (1,1) double {mustBeReal}
            end

            l2g = lgap/2;    % У Ш-сердечников 2 эффектиынх зазора, один в центре обмотке, другой снаружи.
                                    % Если в Ш-сердечнике уже введен зазор,
                                    % то правило не работает, нужно
                                    % вычислять индивидуально центральный и
                                    % боковой

            B = l2g .* obj.A;
            cf_gap = prod(B,"all") / prod(obj.A,"all");
        end

        function wavg_len = windingAverageLength(obj, diameter, bobbin_width)
    
            arguments
                obj 
                diameter (1,1) double {mustBeReal}
                bobbin_width (1,1) double {mustBeReal}
            end

            wavg_len = obj.ln * obj.windingThickness(diameter) / bobbin_width;
        end

    end

    
end
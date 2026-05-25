function [u,trajDB]=DynamicWindowApproach(x,model,goal,evalParam,ob,R)
Vr=CalcDynamicWindow(x,model);  %计算可行速度区间
[evalDB,trajDB]=Evaluation(x,Vr,goal,ob,R,model,evalParam);

if isempty(evalDB)   %  isempty 判断是否为空
    disp('no path to goal!!');
    u=[0;0];return;
end

evalDB=NormalizeEval(evalDB);   % 各评价函数正则化

feval=[]; % 最终评价函数的计算
for id=1:length(evalDB(:,2))
        feval=[feval; evalParam(1:4) * evalDB(id,3:6)'];
end
evalDB=[evalDB feval];
 
[~,ind]=max(feval);% 最优评价函数
u=evalDB(ind,1:2)';% 
end

function Vr=CalcDynamicWindow(x,model)
global dt;
Vs=[0 model(1) -model(2) model(2)];
Vd=[x(4)-model(3)*dt x(4)+model(3)*dt x(5)-model(4)*dt x(5)+model(4)*dt];
Vtmp=[Vs;Vd];
Vr=[max(Vtmp(:,1)) min(Vtmp(:,2)) max(Vtmp(:,3)) min(Vtmp(:,4))];
%  Vr=[ 0.1s后最低速度 0.1s后最高速度 0.1s后最低角速度 0.1s后最高角速度 ]
end

function EvalDB = NormalizeEval(EvalDB)
    % 输入的 EvalDB 列定义:
    % 3: Heading (Benefit: 大好)
    % 4: Dist    (Benefit: 大好)
    % 5: Vel     (Benefit: 大好)
    % 6: Smooth  (Cost:    小好) -> 需要反转为 Benefit
    
    if isempty(EvalDB)
        return;
    end

    % --- 1. Heading (Benefit) ---
    if sum(EvalDB(:,3)) ~= 0
        EvalDB(:,3) = EvalDB(:,3) / sum(EvalDB(:,3));
    end
    
    % --- 2. Dist (Benefit) ---
    if sum(EvalDB(:,4)) ~= 0
        EvalDB(:,4) = EvalDB(:,4) / sum(EvalDB(:,4));
    end
    
    % --- 3. Vel (Benefit) ---
    if sum(EvalDB(:,5)) ~= 0
        EvalDB(:,5) = EvalDB(:,5) / sum(EvalDB(:,5));
    end
    
    % --- 4. Smooth (Cost -> Benefit) 【重点修改】 ---
    if size(EvalDB, 2) >= 6
        smooth_cost = EvalDB(:,6);
        
        % 找到当前采样中的最小值和最大值
        min_s = min(smooth_cost);
        max_s = max(smooth_cost);
        
        if max_s - min_s ~= 0
            % 线性反转：最小的代价 -> 1分，最大的代价 -> 0分
            % score = (max - x) / (max - min)
            smooth_score = (max_s - smooth_cost) / (max_s - min_s);
        else
            % 如果所有路径的平滑度都一样（比如都是直线），给满分
            smooth_score = ones(length(smooth_cost), 1);
        end
        
        % 再次归一化到 Sum (为了和其他指标量级一致，保持论文风格)
        if sum(smooth_score) ~= 0
            EvalDB(:,6) = smooth_score / sum(smooth_score);
        else
             EvalDB(:,6) = smooth_score;
        end
    end
end


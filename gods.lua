module("extensions.gods", package.seeall)
extension = sgs.Package("gods")

huoShen = sgs.General(extension, "huoshen", "god", 4, false)
huoZi = sgs.General(extension, "huozi", "god", 4)

function sendWakeLog(player, name)
    local log = sgs.LogMessage()
    log.type = '#Wake'
    log.from = player
    log.arg = name
    player:getRoom():sendLog(log)
end

huoqiuCard = sgs.CreateSkillCard({
    name = 'huoqiuCard',
    on_effect = function(self, effect)
        local from = effect.from
        local to = effect.to
        local room = to:getRoom()
        local judge = CreateJudge({
            pattern = ".|red",
            reason = self:objectName(),
            who = to,
        })
        room:judge(judge)
        if judge:isGood() then
            from:gainMark('@huozhong')
        elseif judge.card:getSuit() == sgs.Card_Heart then
            local damage = CreateDamage({
                damage = 1,
                from = from,
                to = to,
                nature = sgs.DamageStruct_Fire,
            })
            room:damage(damage)
        elseif judge.card:getSuit() == sgs.Card_Diamond then
            to:turnOver()
        end
    end,
})
yanbaoCard = sgs.CreateSkillCard({
    name = 'yanbaoCard',
    on_effect = function(self, effect)
        local from = effect.from
        local to = effect.to
        local room = to:getRoom()
        local judge = CreateJudge({
            pattern = ".|red",
            reason = self:objectName(),
            who = to,
        })
        from:loseMark('@huozhong', 2)
        room:judge(judge)
        if judge:isGood() then
            from:gainMark('@huozhong')
        else
            local damage = CreateDamage({
                damage = 1,
                from = from,
                to = to,
                nature = sgs.DamageStruct_Fire,
            })
            -- 造成 3 次 1 点火焰伤害
            room:damage(damage)
            room:damage(damage)
            room:damage(damage)
        end
    end,
})
huoqiu = CreateViewAsSkill({
    name = 'huoqiu',
    card = huoqiuCard,
})
yanbao = CreateViewAsSkill({
    name = 'yanbao',
    card = yanbaoCard,
    markName = '@huozhong',
    mark = 2,
})
huozhong = sgs.CreateTriggerSkill({
    name = 'huozhong',
    frequency = sgs.Skill_Wake,
    events = { sgs.EventPhaseStart },
    on_trigger = function(self, _, player)
        local can_trigger = player:isAlive()
                and player:hasSkill(self:objectName())
                and player:getPhase() == sgs.Player_Start
                and player:getMark("huozhong") == 0
                and player:getMark("@huozhong") >= 4
        if not can_trigger then
            return
        end
        sendWakeLog(player, self:objectName())
        local room = player:getRoom()
        room:setPlayerMark(player, 'huozhong', 1)
        room:changeMaxHpForAwakenSkill(player)
        room:acquireSkill(player, 'yanbao')
    end
})
zhire = sgs.CreateTriggerSkill({
    name = "zhire",
    frequency = sgs.Skill_Compulsory,
    events = { sgs.DamageCaused, sgs.Damage },
    on_trigger = function(self, event, player, data)
        local damage = data:toDamage()
        local from = damage.from
        if not from or not from:hasSkill(self:objectName()) then
            return false
        end
        local room = player:getRoom()
        if event == sgs.DamageCaused then
            if damage.nature == sgs.DamageStruct_Fire then
                local count = from:getMark("@zhire")
                if count > 0 then
                    damage.damage = damage.damage + count
                    data:setValue(damage)
                    room:broadcastSkillInvoke(self:objectName())
                    local log = sgs.LogMessage()
                    log.type = '#ZhireDamage'
                    log.arg = self:objectName()
                    log.arg2 = ("%d"):format(count)
                    room:sendLog(log)
                end
            end
        elseif event == sgs.Damage then
            if damage.card and damage.card:isKindOf("FireSlash") then
                local count = player:getMark('#zhire') + 1
                if count == 2 then
                    room:setPlayerMark(player, '#zhire', 0)
                    from:gainMark("@zhire")
                    room:broadcastSkillInvoke(self:objectName())
                else
                    room:setPlayerMark(player, '#zhire', count)
                end
            end
        end
    end,
})
konghuo = sgs.CreateFilterSkill({
    name = 'konghuo',
    view_filter = function(_, to_select)
        return to_select:isKindOf("Slash") and not (to_select:isKindOf("FireSlash") and to_select:isRed())
    end,
    view_as = function(self, card)
        local suit = card:getSuit()
        if suit == sgs.Card_Spade then
            suit = sgs.Card_Heart
        elseif suit == sgs.Card_Club then
            suit = sgs.Card_Diamond
        end
        local fireSlash = sgs.Sanguosha:cloneCard("fire_slash", suit, card:getNumber())
        fireSlash:setSkillName(self:objectName())
        local wrapped = sgs.Sanguosha:getWrappedCard(card:getId())
        wrapped:takeOver(fireSlash)
        return wrapped
    end,
})
function CreateDun(spec)
    return sgs.CreateTriggerSkill({
        name = spec.name,
        frequency = sgs.Skill_Compulsory,
        events = { sgs.EventPhaseStart, sgs.DamageInflicted },
        priority = spec.priority or -1,
        on_trigger = function(self, event, player, data)
            if event == sgs.EventPhaseStart then
                if player:isAlive() and player:hasSkill(self:objectName()) and player:getPhase() == sgs.Player_Start then
                    player:loseAllMarks('@' .. spec.name)
                end
            elseif event == sgs.DamageInflicted then
                local damage = data:toDamage()
                local to = damage.to
                if not to or not to:hasSkill(self:objectName()) then
                    return
                end
                if spec.can_trigger and not spec.can_trigger(to, damage) then
                    return
                end
                local room = to:getRoom()
                room:broadcastSkillInvoke(self:objectName())
                local count = to:getMark("@" .. spec.name)
                local remainDamage = spec.count - count
                if remainDamage <= 0 then
                    local log = sgs.LogMessage()
                    log.type = '#DunAvoid'
                    log.from = to
                    log.arg = self:objectName()
                    room:sendLog(log)
                    return true
                end
                if remainDamage < damage.damage then
                    damage.damage = remainDamage
                    data:setValue(damage)
                end
                local log = sgs.LogMessage()
                log.type = '#DunTrigger'
                log.from = to
                log.arg = self:objectName()
                log.arg2 = ("%d"):format(damage.damage)
                room:sendLog(log)
                to:gainMark("@" .. spec.name, damage.damage)
            end
        end,
    })
end
huodun = CreateDun({
    name = 'huodun',
    count = 1,
    priority = -2,
    can_trigger = function(_, damage)
        return damage.nature == sgs.DamageStruct_Fire
    end
})
shengdun = CreateDun({
    name = 'shengdun',
    count = 2,
    priority = -3,
})
qianchuibailian = sgs.CreateTriggerSkill({
    name = "qianchuibailian",
    frequency = sgs.Skill_Wake,
    events = { sgs.EventPhaseStart, sgs.Damaged },
    priority = -1,
    on_trigger = function(self, event, player, data)
        if event == sgs.EventPhaseStart then
            if player:isAlive()
                    and player:hasSkill(self:objectName())
                    and player:getPhase() == sgs.Player_Start
                    and player:getMark("qianchuibailian") == 0 then
                player:getRoom():setPlayerMark(player, '#qianchuibailian', 0)
            end
        elseif event == sgs.Damaged then
            if not player:isAlive()
                    or not player:hasSkill(self:objectName())
                    or player:getMark("qianchuibailian") > 0 then
                return
            end
            local room = player:getRoom()
            room:broadcastSkillInvoke(self:objectName())
            local count = player:getMark('#qianchuibailian')
            local damage = data:toDamage()
            if count + damage.damage >= 3 then
                sendWakeLog(player, self:objectName())
                room:setPlayerMark(player, '#qianchuibailian', 0)
                room:setPlayerMark(player, 'qianchuibailian', 1)
                room:changeMaxHpForAwakenSkill(player)
                room:acquireSkill(player, 'shengdun')
            else
                room:setPlayerMark(player, '#qianchuibailian', count + damage.damage)
            end
        end
    end,
})
huoShen:addSkill(huoqiu)
huoShen:addSkill(huozhong)
huoShen:addSkill(zhire)
huoZi:addSkill(konghuo)
huoZi:addSkill(huodun)
huoZi:addSkill(qianchuibailian)

local skills = sgs.SkillList()
if not sgs.Sanguosha:getSkill("yanbao") then
    skills:append(yanbao)
end
if not sgs.Sanguosha:getSkill("shengdun") then
    skills:append(shengdun)
end
sgs.Sanguosha:addSkills(skills)

sgs.LoadTranslationTable({
    ["gods"] = "众神",

    ["huoshen"] = "火神",
    ["#huoshen"] = "火神",
    ["huoqiu"] = "火球术",
    [":huoqiu"] = "出牌阶段限一次。<br/>出牌阶段选择一名其他角色进行判定，<br/>若为♥，则对其造成1点火焰伤害；<br/>若为♦，则令其翻面；<br/>若为黑色，自身获得一枚<b>【火种】</b>标记。",
    ["huozhong"] = "火种",
    [":huozhong"] = "觉醒技。<br/>回合开始时，如果你有至少4枚<b>【火种】</b>标记，你失去1点体力上限，然后获得技能<b>【炎爆】</b>。",
    ["@huozhong"] = "火种",
    ["yanbao"] = "炎爆",
    [":yanbao"] = "阶段技。<br/>出牌阶段可以消耗2枚<b>【火种】</b>标记，选择一名其他角色进行判定，<br/>若为红色，则对其造成3次1点火焰伤害；<br/>若为黑色，自身获得一枚<b>【火种】</b>标记。",
    ["zhire"] = "炙热",
    [":zhire"] = "锁定技。<br/>每当你使用火杀累计造成2次伤害，你的火焰伤害永久+1。",
    ["@zhire"] = "炙热",
    ["#ZhireDamage"] = "【%arg】效果被触发，造成火焰伤害 +%arg2 点",

    ["huozi"] = "火之子",
    ["#huozi"] = "火神之子",
    ["konghuo"] = "控火",
    [":konghuo"] = "锁定技。<br/>你的【杀】视为红色【火杀】（♠视为♥、♣视为♦）。",
    ["huodun"] = "火盾",
    [":huodun"] = "锁定技。<br/>每个回合受到的火焰伤害最多为1点。",
    ["@huodun"] = "火盾",
    ["shengdun"] = "圣盾",
    [":shengdun"] = "锁定技。<br/>每个回合受到的伤害最多为2点。",
    ["@shengdun"] = "圣盾",
    ["#DunTrigger"] = "%from 的 【%arg】被触发，本次受到伤害为 %arg2 点",
    ["#DunAvoid"] = "%from 的 【%arg】被触发，免疫本次伤害",
    ["qianchuibailian"] = "千锤百炼",
    [":qianchuibailian"] = "觉醒技。<br/>在一个回合内，累计受到不少于3点伤害后，你失去1点体力上限，然后获得技能<b>【圣盾】</b>",

    ["#Wake"] = "%from 的 【%arg】觉醒！",
})

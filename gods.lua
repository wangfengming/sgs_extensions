module("extensions.gods", package.seeall)
extension = sgs.Package("gods")

huoShen = sgs.General(extension, "huoshen", "god", 4, false)
huoZi = sgs.General(extension, "huozi", "qun", 4)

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
                and player:getMark("yanbao") == 0
                and player:getMark("@huozhong") >= 4
        if not can_trigger then
            return
        end
        local room = player:getRoom()
        room:setPlayerMark(player, 'yanbao', 1)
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
huodun = sgs.CreateTriggerSkill({
    name = "huodun",
    frequency = sgs.Skill_Compulsory,
    events = { sgs.EventPhaseStart, sgs.DamageInflicted },
    priority = -1,
    on_trigger = function(self, event, player, data)
        if event == sgs.EventPhaseStart then
            if player:isAlive() and player:hasSkill(self:objectName()) and player:getPhase() == sgs.Player_Start then
                player:loseMark('@huodun')
            end
        elseif event == sgs.DamageInflicted then
            local damage = data:toDamage()
            local to = damage.to
            if not to or not to:hasSkill(self:objectName()) then
                return
            end
            if damage.nature ~= sgs.DamageStruct_Fire then
                return
            end
            local room = to:getRoom()
            room:broadcastSkillInvoke(self:objectName())
            if to:getMark("@huodun") > 0 then
                local log = sgs.LogMessage()
                log.type = '#HuodunAvoid'
                log.from = to
                log.arg = self:objectName()
                room:sendLog(log)
                return true
            end
            to:gainMark("@huodun")
            local log = sgs.LogMessage()
            log.type = '#HuodunStart'
            log.from = to
            log.arg = self:objectName()
            log.arg2 = "1"
            room:sendLog(log)
            damage.damage = 1
            data:setValue(damage)
        end
    end,
})
huoShen:addSkill(huoqiu)
huoShen:addSkill(huozhong)
huoShen:addSkill(zhire)
huoZi:addSkill(konghuo)
huoZi:addSkill(huodun)

local skills = sgs.SkillList()
if not sgs.Sanguosha:getSkill("yanbao") then
    skills:append(yanbao)
end
sgs.Sanguosha:addSkills(skills)

sgs.LoadTranslationTable({
    ["gods"] = "众神",

    ["huoshen"] = "火神",
    ["#huoshen"] = "火神",
    ["huoqiu"] = "火球术",
    [":huoqiu"] = "出牌阶段限一次。<br/>出牌阶段选择一名其他角色进行判断，<br/>若为♥，则对其造成1点火焰伤害；<br/>若为♦，则令其翻面；<br/>若为黑色，自身获得一枚<b>【火种】</b>标记。",
    ["huozhong"] = "火种",
    [":huozhong"] = "觉醒技。<br/>回合开始时，如果你有至少4枚<b>【火种】</b>标记，获得技能<b>【天火】</b>。",
    ["@huozhong"] = "火种",
    ["yanbao"] = "炎爆",
    [":yanbao"] = "阶段技。<br/>出牌阶段可以消耗2枚<b>【火种】</b>标记，选择一名其他角色进行判断，<br/>若为红色，则对其造成3次1点火焰伤害；<br/>若为黑色，自身获得一枚<b>【火种】</b>标记。",
    ["zhire"] = "炙热",
    [":zhire"] = "锁定技。<br/>每当你使用火杀累计造成2次伤害，你的火焰伤害永久+1。",
    ["@zhire"] = "炙热",
    ["#ZhireDamage"] = "【%arg】效果被触发，造成火焰伤害 +%arg2 点",

    ["huozi"] = "火之子",
    ["#huozi"] = "火神之子",
    ["konghuo"] = "控火",
    [":konghuo"] = "锁定技，你的【杀】视为红色【火杀】（♠视为♥、♣视为♦）。",
    ["huodun"] = "火盾",
    [":huodun"] = "锁定技，每个回合你受到的火焰伤害最多为1点。",
    ["@huodun"] = "火盾",
    ["#HuodunStart"] = "%from 的 【%arg】被触发，本次火焰伤害最多为 %arg2 点；且直到下回合开始，免疫火焰伤害",
    ["#HuodunAvoid"] = "%from 的 【%arg】被触发，免疫本次火焰伤害",
})

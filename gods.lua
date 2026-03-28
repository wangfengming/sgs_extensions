module('extensions.gods', package.seeall)
extension = sgs.Package('gods')

-- 火神
huoshen = sgs.General(extension, 'huoshen', 'god', 4, false)
-- 火之子
huozi = sgs.General(extension, 'huozi', 'god', 4)
-- 学神
xueshen = sgs.General(extension, 'xueshen', 'god', 4)
-- 战神
zhanshen = sgs.General(extension, 'zhanshen', 'god', 4, false)
-- 武器大师
wuqidashi = sgs.General(extension, 'wuqidashi', 'god', 4, false)

-- 孙权
sunquan_s = sgs.General(extension, 'sunquan_s$', 'wu', 4)
-- 甘宁
ganning_s = sgs.General(extension, 'ganning_s', 'wu', 4)
-- 甘宁
ganning_r = sgs.General(extension, 'ganning_r', 'wu', 4)
-- 陆逊
luxun_s = sgs.General(extension, 'luxun_s', 'wu', 3)
-- 赵云
zhaoyun_s = sgs.General(extension, 'zhaoyun_s', 'shu', 4)
-- 张飞
zhangfei_s = sgs.General(extension, 'zhangfei_s', 'shu', 4)
-- 华佗
huatuo_s = sgs.General(extension, 'huatuo_s', 'qun', 3)
-- 华佗
huatuo_r = sgs.General(extension, 'huatuo_r', 'qun', 4)
-- 关羽
guanyu_s = sgs.General(extension, 'guanyu_s', 'shu', 4)

-- 火球
huoqiuCard = sgs.CreateSkillCard({
    name = 'huoqiu',
    on_effect = function(self, effect)
        local from = effect.from
        local to = effect.to
        local room = to:getRoom()
        local judge = helper.CreateJudge({
            pattern = '.|red',
            reason = self:objectName(),
            who = from,
            good = true,
        })
        room:judge(judge)
        if judge:isGood() then
            local damage = helper.CreateDamage({
                damage = 1,
                from = from,
                to = to,
                nature = sgs.DamageStruct_Fire,
            })
            room:damage(damage)
        else
            from:drawCards(1, self:objectName())
        end
    end,
})
huoqiu = helper.CreateViewAsSkill({
    name = 'huoqiu',
    card = huoqiuCard,
    n = 1,
})
-- 炎爆
yanbaoCard = sgs.CreateSkillCard({
    name = 'yanbao',
    on_effect = function(self, effect)
        local from = effect.from
        local to = effect.to
        local room = to:getRoom()
        local judge = helper.CreateJudge({
            pattern = '.|red',
            reason = self:objectName(),
            who = from,
            good = true,
        })
        room:judge(judge)
        if judge:isGood() then
            local damage = helper.CreateDamage({
                damage = 1,
                from = from,
                to = to,
                nature = sgs.DamageStruct_Fire,
            })
            room:damage(damage)
            if judge.card:getSuit() == sgs.Card_Diamond then
                room:damage(damage)
            end
        else
            from:drawCards(1, self:objectName())
        end
    end,
})
yanbao = helper.CreateViewAsSkill({
    name = 'yanbao',
    card = yanbaoCard,
    n = 1,
    useTimes = 2,
})
-- 火种
huozhong = sgs.CreateTriggerSkill({
    name = 'huozhong',
    frequency = sgs.Skill_Wake,
    events = { sgs.DamageCaused, sgs.Damage },
    on_trigger = function(self, event, player, data)
        local damage = data:toDamage()
        local from = damage.from
        if not from or not from:hasSkill(self:objectName()) then
            return false
        end
        local room = player:getRoom()
        if event == sgs.DamageCaused then
            if damage.nature == sgs.DamageStruct_Fire and from:getMark('@huozhong') > 0 then
                damage.damage = damage.damage + 1
                data:setValue(damage)
                room:broadcastSkillInvoke(self:objectName())
                local log = sgs.LogMessage()
                log.type = '#HuoZhongDamage'
                log.arg = self:objectName()
                room:sendLog(log)
            end
        elseif event == sgs.Damage then
            if damage.card and damage.card:isKindOf('FireSlash') and player:getMark(self:objectName()) == 0 then
                from:gainMark('@huozhong')
                room:broadcastSkillInvoke(self:objectName())
                room:notifySkillInvoked(player, self:objectName())
                room:setPlayerMark(player, self:objectName(), 1)
                helper.sendWakeLog(player, self:objectName())
                room:changeMaxHpForAwakenSkill(player, 0)
                room:detachSkillFromPlayer(player, 'huoqiu')
                room:acquireSkill(player, 'yanbao')
            end
        end
    end,
})
-- 控火
konghuo = sgs.CreateTriggerSkill({
    name = 'konghuo',
    frequency = sgs.Skill_Compulsory,
    events = { sgs.Predamage, sgs.DamageForseen },
    on_trigger = function(self, event, player, data)
        local damage = data:toDamage()
        if damage.nature ~= sgs.DamageStruct_Normal or not player:hasSkill(self:objectName()) then
            return
        end
        local room = player:getRoom()
        damage.nature = sgs.DamageStruct_Fire
        data:setValue(damage)
        room:broadcastSkillInvoke(self:objectName())
        local log = sgs.LogMessage()
        log.type = '#KonghuoDamage'
        log.from = player
        log.arg = self:objectName()
        room:sendLog(log)
    end,
})
konghuo_filter = sgs.CreateFilterSkill({
    name = '#konghuo_filter',
    view_filter = function(_, to_select)
        return to_select:isKindOf('Slash')
            and not to_select:isKindOf('FireSlash')
            and not to_select:isKindOf('ThunderSlash')
    end,
    view_as = function(self, card)
        local fireSlash = sgs.Sanguosha:cloneCard('fire_slash', card:getSuit(), card:getNumber())
        fireSlash:setSkillName(konghuo:objectName())
        local wrapped = sgs.Sanguosha:getWrappedCard(card:getId())
        wrapped:takeOver(fireSlash)
        return wrapped
    end,
})
-- 锤炼
chuilian = sgs.CreateTriggerSkill({
    name = 'chuilian',
    frequency = sgs.Skill_Wake,
    events = { sgs.HpChanged, sgs.EnterDying },
    priority = -1,
    on_trigger = function(self, event, player, data)
        if not player:isAlive()
            or not player:hasSkill(self:objectName())
            or player:getMark(self:objectName()) > 0
            or player:getHp() > 1 then
            return
        end
        local room = player:getRoom()
        room:broadcastSkillInvoke(self:objectName())
        room:notifySkillInvoked(player, self:objectName())
        room:setPlayerMark(player, self:objectName(), 1)
        helper.sendWakeLog(player, self:objectName())
        local recover = sgs.RecoverStruct()
        recover.recover = 2
        recover.who = player
        room:recover(player, recover)
        room:changeMaxHpForAwakenSkill(player, 0)
        room:acquireSkill(player, 'huodun')
        room:acquireSkill(player, 'huoqiang')
        return false
    end,
})
-- 盾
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
                local count = to:getMark('@' .. spec.name)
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
                log.arg2 = ('%d'):format(damage.damage)
                room:sendLog(log)
                to:gainMark('@' .. spec.name, damage.damage)
            end
        end,
    })
end
-- 火盾
huodun = CreateDun({
    name = 'huodun',
    count = 1,
    priority = -1,
    can_trigger = function(_, damage)
        return damage.nature == sgs.DamageStruct_Fire
    end
})
huoqiang = sgs.CreateDistanceSkill({
    name = 'huoqiang',
    correct_func = function(self, from, to)
        if to:hasSkill(self:objectName()) then
            return 2
        end
        return 0
    end
})
-- 好学
haoxue = sgs.CreateTriggerSkill({
    name = 'haoxue',
    frequency = sgs.Skill_Frequent,
    events = { sgs.Damage, sgs.Damaged },
    on_trigger = function(self, event, player, data)
        local damage = data:toDamage()
        if damage.damage <= 0 or damage.from == damage.to then
            return false
        end
        local target
        if event == sgs.Damage then
            target = damage.to
        else
            target = damage.from
        end
        if not target then
            return false
        end
        local room = player:getRoom()
        for i = 1, damage.damage do
            local exists_skills = {}
            for _, skill in sgs.qlist(player:getVisibleSkillList()) do
                exists_skills[skill:objectName()] = true
            end
            local new_skills = {}
            for _, skill in sgs.qlist(target:getVisibleSkillList()) do
                if exists_skills[skill:objectName()] == nil then
                    table.insert(new_skills, skill:objectName())
                end
            end
            if #new_skills == 0 then
                return false
            end
            if not player:askForSkillInvoke(self:objectName()) then
                return false
            end
            local choices_str = table.concat(new_skills, '+') .. '+cancel'
            local choice = room:askForChoice(player, self:objectName(), choices_str)
            if choice == 'cancel' then
                return false
            end
            room:broadcastSkillInvoke(self:objectName())
            room:notifySkillInvoked(player, self:objectName())
            room:acquireSkill(player, choice)
        end
    end
})
-- 战
zhan = sgs.CreateTriggerSkill({
    name = 'zhan',
    frequency = sgs.Skill_Compulsory,
    events = { sgs.Damage, sgs.Damaged },
    on_trigger = function(self, event, player, data)
        local damage = data:toDamage()
        if damage.damage <= 0 then
            return false
        end
        local target
        if event == sgs.Damage then
            target = damage.to
        else
            target = damage.from
        end
        local room = player:getRoom()
        for i = 1, damage.damage do
            if not player:isAlive() then
                return false
            end
            local card_id = room:getNCards(1, false):at(0)
            local card = sgs.Sanguosha:getCard(card_id)
            room:obtainCard(player, card, false)
            if target and target:isAlive() then
                room:drawCards(target, 1, self:objectName())
            end
            room:showCard(player, card_id)
            local suit = card:getSuit()
            if suit == sgs.Card_Heart then
                local recover = sgs.RecoverStruct()
                recover.recover = 1
                recover.who = player
                room:recover(player, recover)
            elseif suit == sgs.Card_Diamond then
                helper.gainMaxHp(player)
            end
        end
        return false
    end
})

-- 连弩
liannu = sgs.CreateTargetModSkill({
    name = 'liannu',
    residue_func = function(self, from, card)
        if from:hasSkill(self:objectName()) then
            return 1000
        end
        return 0
    end
})
-- 雌雄
cixiong = sgs.CreateTriggerSkill({
    name = 'cixiong',
    events = { sgs.TargetSpecified },
    on_trigger = function(self, event, player, data)
        local use = data:toCardUse()
        if not use.card or not use.card:isKindOf("Slash") then
            return false
        end
        if not use.from:hasSkill(self:objectName()) then
            return false
        end
        local room = player:getRoom()
        for _, to in sgs.qlist(use.to) do
            if use.from:isMale() and to:isFemale() or use.from:isFemale() and to:isMale() then
                if use.from:askForSkillInvoke(self:objectName()) then
                    room:setEmotion(use.from, 'weapon/double_sword')
                    local draw_card = false
                    if not to:canDiscard(to, 'h') then
                        draw_card = true
                    else
                        local prompt = ('double-sword-card:%s'):format(use.from:objectName())
                        local card = room:askForCard(to, '.', prompt, data)
                        if not card then
                            draw_card = true
                        end
                    end
                    if draw_card then
                        use.from:drawCards(1, self:objectName())
                    end
                end
            end
        end
        return false
    end
})
-- 青钢
qinggang = sgs.CreateTriggerSkill({
    name = 'qinggang',
    frequency = sgs.Skill_Compulsory,
    events = { sgs.TargetSpecified },
    on_trigger = function(self, event, player, data)
        local use = data:toCardUse()
        if not use.card or not use.card:isKindOf("Slash") then
            return false
        end
        if not use.from:hasSkill(self:objectName()) then
            return false
        end
        local do_anim = false
        local room = player:getRoom()
        for _, to in sgs.qlist(use.to) do
            do_anim = do_anim
                or (to:getArmor() and to:hasArmorEffect(to:getArmor():objectName()))
                or to:hasSkills('bazhen|linglong|bossmanjia')
            to:addQinggangTag(use.card)
        end
        if do_anim then
            room:setEmotion(use.from, 'weapon/qinggang_sword');
        end
        return false
    end
})
-- 偃月
yanyue = sgs.CreateTriggerSkill({
    name = 'yanyue',
    events = { sgs.SlashMissed },
    on_trigger = function(self, event, player, data)
        local effect = data:toSlashEffect()
        if not effect.from:hasSkill(self:objectName()) then
            return false
        end
        if not effect.to or not effect.to:isAlive() then
            return false
        end
        if not effect.from:canSlash(effect.to, nil, false) then
            return false
        end
        effect.from:setFlags('BladeUse')
        local room = player:getRoom()
        local use = room:askForUseSlashTo(effect.from, effect.to, ('blade-slash:%s'):format(effect.to:objectName()), false, true)
        if not use then
            effect.from:setFlags('-BladeUse')
        end
        return use
    end
})
-- 丈八
zhangba = sgs.CreateViewAsSkill({
    name = 'zhangba',
    n = 2,
    response_or_use = true,
    view_filter = function(self, selected, to_select)
        return #selected < 2 and not to_select:isEquipped()
    end,
    view_as = function(self, cards)
        if #cards ~= 2 then
            return nil
        end
        local slash = sgs.Sanguosha:cloneCard('slash', sgs.Card_SuitToBeDecided, 0)
        slash:setSkillName(self:objectName())
        for _, card in ipairs(cards) do
            slash:addSubcard(card:getId())
        end
        return slash
    end,
    enabled_at_play = function(self, player)
        return sgs.Slash_IsAvailable(player)
    end,
    enabled_at_response = function(self, player, pattern)
        return pattern == 'slash'
    end
})
zhangba_emotion = sgs.CreateTriggerSkill({
    name = '#zhangba_emotion',
    frequency = sgs.Skill_Compulsory,
    events = { sgs.PreCardUsed, sgs.CardResponded },
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local card = helper.getUseOrRespondCard(event, data)
        if card and card:isKindOf('Slash') and card:getSkillName() == zhangba:objectName() then
            room:setEmotion(player, 'weapon/spear')
        end
        return false
    end
})
-- 贯石
guanshi = sgs.CreateTriggerSkill({
    name = 'guanshi',
    events = { sgs.SlashMissed },
    on_trigger = function(self, event, player, data)
        local effect = data:toSlashEffect()
        local room = player:getRoom()
        if not effect.to or not effect.to:isAlive() then
            return false
        end
        if not effect.from:hasSkill(self:objectName()) then
            return false
        end
        if player:getCardCount() < 2 then
            return false
        end
        local prompt = ('@axe:%s'):format(effect.to:objectName())
        local card = room:askForCard(player, '@axe', prompt, data, self:objectName())
        if card then
            room:setEmotion(player, 'weapon/axe')
            room:slashResult(effect, nil)
        end
        return false
    end
})
-- 方天
fangtian = sgs.CreateTargetModSkill({
    name = 'fangtian',
    extra_target_func = function(self, from, card)
        if from:hasSkill(self:objectName()) and from:isLastHandCard(card) then
            return 2
        end
        return 0
    end
})
-- 麒麟
qilin = sgs.CreateTriggerSkill({
    name = 'qilin',
    events = { sgs.DamageCaused },
    on_trigger = function(self, event, player, data)
        local damage = data:toDamage()
        if player == nil then
            return false
        end
        if not damage.from or not damage.from:hasSkill(self:objectName()) then
            return false
        end
        if not damage.card or not damage.card:isKindOf('Slash') then
            return false
        end
        if not damage.by_user or damage.chain or damage.transfer then
            return false
        end
        local horses = {}
        local dhorse = damage.to:getDefensiveHorse()
        local ohorse = damage.to:getOffensiveHorse()
        if dhorse and damage.from:canDiscard(damage.to, dhorse:getEffectiveId()) then
            table.insert(horses, 'dhorse')
        end
        if ohorse and damage.from:canDiscard(damage.to, ohorse:getEffectiveId()) then
            table.insert(horses, 'ohorse')
        end
        if #horses == 0 then
            return false
        end
        if not player:askForSkillInvoke(self:objectName(), data) then
            return false
        end
        local room = player:getRoom()
        room:setEmotion(player, 'weapon/kylin_bow')
        local choices_str = table.concat(horses, '+')
        local horse_type = room:askForChoice(player, self:objectName(), choices_str)
        if horse_type == 'dhorse' then
            room:throwCard(dhorse, damage.to, damage.from)
        elseif horse_type == 'ohorse' then
            room:throwCard(ohorse, damage.to, damage.from)
        end
        return false
    end
})
-- 寒冰
hanbing = sgs.CreateTriggerSkill({
    name = 'hanbing',
    events = { sgs.DamageCaused },
    on_trigger = function(self, event, player, data)
        local damage = data:toDamage()
        if player == nil then
            return false
        end
        if not damage.from or not damage.from:hasSkill(self:objectName()) then
            return false
        end
        if not damage.card or not damage.card:isKindOf('Slash') then
            return false
        end
        if not damage.by_user or damage.chain or damage.transfer then
            return false
        end
        if damage.to:isNude() then
            return false
        end
        if not player:askForSkillInvoke(self:objectName(), data) then
            return false
        end
        local room = player:getRoom()
        room:setEmotion(player, 'weapon/ice_sword')
        if damage.from:canDiscard(damage.to, 'he') then
            local card_id = room:askForCardChosen(player, damage.to, 'he', 'ice_sword', false, sgs.Card_MethodDiscard)
            room:throwCard(sgs.Sanguosha:getCard(card_id), damage.to, damage.from)
            if damage.from:isAlive() and damage.to:isAlive() and damage.from:canDiscard(damage.to, 'he') then
                card_id = room:askForCardChosen(player, damage.to, 'he', 'ice_sword', false, sgs.Card_MethodDiscard)
                room:throwCard(sgs.Sanguosha:getCard(card_id), damage.to, damage.from)
            end
        end
        return true
    end
})
-- 朱雀
zhuque = sgs.CreateOneCardViewAsSkill({
    name = 'zhuque',
    filter_pattern = '%slash',
    response_or_use = true,
    view_as = function(self, card)
        local slash = sgs.Sanguosha:cloneCard('fire_slash', card:getSuit(), card:getNumber())
        slash:addSubcard(card:getId())
        slash:setSkillName(self:objectName())
        return slash
    end,
    enabled_at_play = function(self, player)
        return sgs.Slash_IsAvailable(player)
    end,
    enabled_at_response = function(self, player, pattern)
        return pattern == 'slash' and sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_RESPONSE_USE
    end
})
-- 古锭
guding = sgs.CreateTriggerSkill({
    name = 'guding',
    frequency = sgs.Skill_Compulsory,
    events = { sgs.DamageCaused },
    on_trigger = function(self, event, player, data)
        local damage = data:toDamage()
        if player == nil then
            return false
        end
        if not damage.from or not damage.from:hasSkill(self:objectName()) then
            return false
        end
        if not damage.card or not damage.card:isKindOf('Slash') then
            return false
        end
        if not damage.by_user or damage.chain or damage.transfer then
            return false
        end
        if not damage.to:isKongcheng() then
            return false
        end

        local room = player:getRoom()
        room:setEmotion(player, 'weapon/guding_blade')

        local log = sgs.LogMessage()
        log.type = '#GudingBladeEffect'
        log.from = player
        log.to:append(damage.to)
        log.arg = ('%d'):format(damage.damage)
        log.arg2 = ('%d'):format(damage.damage + 1)
        room:sendLog(log)

        damage.damage = damage.damage + 1
        data:setValue(damage)

        return false
    end
})
-- 锻造
duanzao = sgs.CreateOneCardViewAsSkill({
    name = 'duanzao',
    response_or_use = true,
    view_filter = function(self, to_select)
        local card = to_select
        local use_reason = sgs.Sanguosha:getCurrentCardUseReason()
        if use_reason == sgs.CardUseStruct_CARD_USE_REASON_PLAY then
            return card:isKindOf('Weapon')
        elseif use_reason == sgs.CardUseStruct_CARD_USE_REASON_RESPONSE
            or use_reason == sgs.CardUseStruct_CARD_USE_REASON_RESPONSE_USE then
            local pattern = sgs.Sanguosha:getCurrentCardUsePattern()
            if pattern == 'iron_chain' then
                return card:isKindOf('Weapon')
            end
        end
        return false
    end,
    enabled_at_play = function(self, player)
        return true
    end,
    enabled_at_response = function(self, player, pattern)
        return pattern == 'iron_chain'
    end,
    view_as = function(self, card)
        local vs_card = sgs.Sanguosha:cloneCard('iron_chain', card:getSuit(), card:getNumber())
        vs_card:addSubcard(card:getId())
        vs_card:setSkillName(self:objectName())
        return vs_card
    end
})
duanzao_distance = sgs.CreateTargetModSkill({
    name = '#duanzao_distance',
    distance_limit_func = function(self, from, card)
        if from:hasSkill(self:objectName()) then
            return 5
        end
        return 0
    end
})
-- 制衡
zhiheng_sCard = sgs.CreateSkillCard({
    name = 'zhiheng_s',
    filter = function(self, targets, to_select, player)
        return #targets < 1 and (to_select:getHandcardNum() ~= 0 or player:getHandcardNum() ~= 0)
    end,
    on_effect = function(self, effect)
        local from = effect.from
        local to = effect.to
        local n = from:getHandcardNum()
        if to:getHandcardNum() > 0 then
            to:throwAllHandCards()
        end
        if n > 0 then
            to:drawCards(n, zhiheng_s:objectName())
        end
    end,
})
zhiheng_s = helper.CreateViewAsSkill({
    name = 'zhiheng_s',
    card = zhiheng_sCard,
})
-- 奇袭
qixi_s = sgs.CreateTriggerSkill({
    name = 'qixi_s',
    frequency = sgs.Skill_Frequent,
    events = { sgs.CardUsed, sgs.CardResponded },
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local card = helper.getUseOrRespondCard(event, data)
        if not card
            or (card:getHandlingMethod() ~= sgs.Card_MethodUse and card:getHandlingMethod() ~= sgs.Card_MethodResponse)
            or not card:isBlack() then
            return
        end
        local targets = sgs.SPlayerList()
        for _, p in sgs.qlist(room:getOtherPlayers(player)) do
            if p:getCardCount(true, true) > 0 then
                targets:append(p)
            end
        end
        local target = targets:length() > 0
            and room:askForPlayerChosen(player, targets, self:objectName(), '@dummy-dismantlement', true)
        if not target then
            return
        end
        room:broadcastSkillInvoke(self:objectName())
        local dismantlement = sgs.Sanguosha:cloneCard('dismantlement', sgs.Card_NoSuit, 0)
        dismantlement:setSkillName(self:objectName())
        local use = sgs.CardUseStruct()
        use.from = player
        use.to:append(target)
        use.card = dismantlement
        room:useCard(use)
    end
})
-- 奇袭
qixi_rCard = sgs.CreateSkillCard({
    name = 'qixi_r',
    filter = function(self, targets, to_select, player)
        return #targets < 1 and to_select:getCardCount(true, true) > 0
    end,
    on_effect = function(self, effect)
        local from = effect.from
        local to = effect.to
        local room = to:getRoom()
        local card_id = room:askForCardChosen(from, to, 'hej', self:objectName(), false)
        local card = sgs.Sanguosha:getCard(card_id)
        room:obtainCard(from, card, false)
    end,
})
qixi_r = helper.CreateViewAsSkill({
    name = 'qixi_r',
    card = qixi_rCard,
})
-- 龙胆
longdan_s = sgs.CreateOneCardViewAsSkill({
    name = 'longdan_s',
    response_or_use = true,
    view_filter = function(self, to_select)
        local card = to_select
        local use_reason = sgs.Sanguosha:getCurrentCardUseReason()
        if use_reason == sgs.CardUseStruct_CARD_USE_REASON_PLAY then
            return card:isKindOf('Jink')
                or card:isKindOf('Peach')
                or card:isKindOf('Analeptic')
                or card:isKindOf('SavageAssault')
                or card:isKindOf('ArcheryAttack')
                or card:isKindOf('Snatch')
                or card:isKindOf('Dismantlement')
                or card:isKindOf('EquipCard')
        elseif use_reason == sgs.CardUseStruct_CARD_USE_REASON_RESPONSE
            or use_reason == sgs.CardUseStruct_CARD_USE_REASON_RESPONSE_USE then
            local pattern = sgs.Sanguosha:getCurrentCardUsePattern()
            if pattern == 'slash' then
                return card:isKindOf('Jink')
            elseif pattern == 'jink' then
                return card:isKindOf('Slash')
            elseif pattern == 'peach' then
                return card:isKindOf('Analeptic')
            elseif pattern == 'peach+analeptic' then
                return card:isKindOf('Peach') or card:isKindOf('Analeptic')
            elseif pattern == 'analeptic' then
                return card:isKindOf('Peach')
            elseif pattern == 'savage_assault' then
                return card:isKindOf('ArcheryAttack')
            elseif pattern == 'archery_attack' then
                return card:isKindOf('SavageAssault')
            elseif pattern == 'snatch' then
                return card:isKindOf('Dismantlement')
            elseif pattern == 'dismantlement' then
                return card:isKindOf('Snatch')
            elseif pattern == 'iron_chain' then
                return card:isKindOf('EquipCard')
            end
        end
        return false
    end,
    enabled_at_play = function(self, player)
        return true
    end,
    enabled_at_response = function(self, player, pattern)
        return pattern == 'slash'
            or pattern == 'jink'
            or ((pattern == 'peach' or pattern == 'peach+analeptic') and player:getMark('Global_PreventPeach') == 0)
            or pattern == 'analeptic'
            or pattern == 'savage_assault'
            or pattern == 'archery_attack'
            or pattern == 'snatch'
            or pattern == 'dismantlement'
            or pattern == 'iron_chain'
    end,
    view_as = function(self, card)
        local card_name
        if card:isKindOf('Slash') then
            card_name = 'jink'
        elseif card:isKindOf('Jink') then
            card_name = 'slash'
        elseif card:isKindOf('Peach') then
            card_name = 'analeptic'
        elseif card:isKindOf('Analeptic') then
            card_name = 'peach'
        elseif card:isKindOf('SavageAssault') then
            card_name = 'archery_attack'
        elseif card:isKindOf('ArcheryAttack') then
            card_name = 'savage_assault'
        elseif card:isKindOf('Snatch') then
            card_name = 'dismantlement'
        elseif card:isKindOf('Dismantlement') then
            card_name = 'snatch'
        elseif card:isKindOf('EquipCard') then
            card_name = 'iron_chain'
        else
            return nil
        end
        local vs_card = sgs.Sanguosha:cloneCard(card_name, card:getSuit(), card:getNumber())
        vs_card:addSubcard(card:getId())
        vs_card:setSkillName(self:objectName())
        return vs_card
    end
})
-- 龙胆摸牌
longdan_draw = sgs.CreateTriggerSkill({
    name = '#longdan_draw',
    frequency = sgs.Skill_Compulsory,
    events = { sgs.CardUsed, sgs.CardResponded },
    on_trigger = function(self, event, player, data)
        local card = helper.getUseOrRespondCard(event, data)
        if not card
            or card:getSkillName() ~= longdan_s:objectName() then
            return
        end
        player:drawCards(1, self:objectName())
    end
})
-- 谦逊
qianxun_s = sgs.CreateProhibitSkill({
    name = 'qianxun_s',
    is_prohibited = function(self, from, to, card, others)
        return to:hasSkill(self:objectName()) and (
            card:isKindOf('Snatch') -- 顺手牵羊
                or card:isKindOf('Indulgence') -- 热不思蜀
                or card:isKindOf('SupplyShortage') -- 兵粮寸断
        )
    end
})
-- 连营
lianying_s = sgs.CreateTriggerSkill({
    name = 'lianying_s',
    frequency = sgs.Skill_Frequent,
    events = { sgs.CardsMoveOneTime },
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local move = data:toMoveOneTime()
        if move.from
            and move.from:objectName() == player:objectName()
            and move.from_places:contains(sgs.Player_PlaceHand) then
            local handcardNum = player:getHandcardNum()
            if handcardNum < 2 and room:askForSkillInvoke(player, self:objectName()) then
                room:broadcastSkillInvoke(self:objectName())
                player:drawCards(2 - handcardNum, self:objectName())
            end
        end
    end
})
-- 咆哮
paoxiao_s = sgs.CreateTriggerSkill({
    name = 'paoxiao_s',
    frequency = sgs.Skill_Compulsory,
    events = { sgs.CardUsed, sgs.CardResponded },
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local card = helper.getUseOrRespondCard(event, data)
        if not card
            or (card:getHandlingMethod() ~= sgs.Card_MethodUse and card:getHandlingMethod() ~= sgs.Card_MethodResponse)
            or not card:isKindOf('Slash') then
            return
        end
        room:broadcastSkillInvoke(self:objectName())
        player:drawCards(1, self:objectName())
    end
})
paoxiao_count = sgs.CreateTargetModSkill({
    name = '#paoxiao_count',
    residue_func = function(self, from, card)
        if from:hasSkill(paoxiao_s:objectName()) then
            return 4
        end
        return 0
    end
})
-- 延寿
yanshou = sgs.CreateTriggerSkill({
    name = 'yanshou',
    frequency = sgs.Skill_Compulsory,
    events = { sgs.EventPhaseStart, sgs.CardUsed },
    on_trigger = function(self, event, player, data)
        if not player:isAlive()
            or not player:hasSkill(self:objectName()) then
            return
        end
        local room = player:getRoom()

        -- 回合结束时，如果有标记，则摸牌
        if event == sgs.EventPhaseStart then
            if player:getPhase() == sgs.Player_Finish then
                local count = player:getMark('@yanshou')
                if count > 0 then
                    room:broadcastSkillInvoke(self:objectName())
                    room:notifySkillInvoked(player, self:objectName())
                    player:drawCards(count, self:objectName())
                end
            end
            return
        end

        local use = data:toCardUse()
        local card = use.card
        if not card
            or not card:isKindOf('Peach')
            or player:getPhase() ~= sgs.Player_NotActive then
            return
        end

        local hasTrigger = false

        -- 目标增加1点体力上限
        function handleForTarget(target)
            if not target or not target:isAlive() then
                return
            end
            if target:getMark('@yanshou_max_hp') > 0 then
                return
            end
            hasTrigger = true
            helper.gainMaxHp(target)
            target:gainMark('@yanshou_max_hp')
        end
        for _, to in sgs.qlist(use.to) do
            handleForTarget(to)
        end

        -- 华佗摸牌
        local card_id = room:getNCards(1, false):at(0)
        local draw_card = sgs.Sanguosha:getCard(card_id)
        room:obtainCard(player, draw_card, false)
        room:showCard(player, card_id)
        local maxDrawCard = 2
        if draw_card:isRed() and player:getMark('@yanshou') < maxDrawCard then
            -- 如果是红色，华佗回合结束时摸牌+1
            hasTrigger = true
            player:gainMark('@yanshou')
        end

        if hasTrigger then
            room:broadcastSkillInvoke(self:objectName())
            room:notifySkillInvoked(player, self:objectName())
        end
    end
})
-- 刮骨
guagu_r = sgs.CreateTriggerSkill({
    name = 'guagu_r',
    frequency = sgs.Skill_Compulsory,
    events = { sgs.GameStart, sgs.Damaged },
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.GameStart then
            local damage = helper.CreateDamage({
                damage = 1,
                from = player,
                to = player,
                nature = sgs.DamageStruct_Normal,
            })
            room:damage(damage)
            return
        end
        local damage = data:toDamage()
        if damage.damage <= 0 then
            return false
        end
        local maxGainMaxHp = 4
        local alreadyGainMaxHp = player:getMark('@guagu_r_max_hp')
        if alreadyGainMaxHp == maxGainMaxHp then
            return
        end
        room:broadcastSkillInvoke(self:objectName())
        player:gainMark('@guagu_r', damage.damage)
        local count = player:getMark('@guagu_r')
        local gainMaxHp = helper.min(math.floor(count / 2), maxGainMaxHp - alreadyGainMaxHp)
        alreadyGainMaxHp = alreadyGainMaxHp + gainMaxHp
        if gainMaxHp > 0 then
            helper.gainMaxHp(player, gainMaxHp)
            player:gainMark('@guagu_r_max_hp', gainMaxHp)
        end
        local remainder = count % 2
        if alreadyGainMaxHp == maxGainMaxHp then
            player:loseMark('@guagu_r', count)
        elseif remainder ~= count then
            player:loseMark('@guagu_r', count - remainder)
        end
    end
})
-- 疗伤
liaoshang = sgs.CreateTriggerSkill({
    name = 'liaoshang',
    frequency = sgs.Skill_Compulsory,
    events = { sgs.CardUsed, sgs.CardResponded },
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local card = helper.getUseOrRespondCard(event, data)
        if card and card:isRed() then
            room:broadcastSkillInvoke(self:objectName())
            if player:getMark('@liaoshang') == 1 then
                player:loseMark('@liaoshang')
                local recover = sgs.RecoverStruct()
                recover.recover = 1
                recover.who = player
                room:recover(player, recover)
            else
                player:gainMark('@liaoshang')
            end
        end
    end
})
-- 武神
wushen_s = sgs.CreateTriggerSkill({
    name = 'wushen_s',
    frequency = sgs.Skill_Compulsory,
    events = { sgs.CardUsed, sgs.CardResponded },
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local card = helper.getUseOrRespondCard(event, data)
        if not card
            or (card:getHandlingMethod() ~= sgs.Card_MethodUse and card:getHandlingMethod() ~= sgs.Card_MethodResponse)
            or not card:isRed() then
            return
        end
        room:broadcastSkillInvoke(self:objectName())
        player:drawCards(1, self:objectName())
    end
})

-- 添加技能
helper.AddGlobalSkills({
    yanbao = yanbao,
    huodun = huodun,
    huoqiang = huoqiang,
})

-- 火神
huoshen:addSkill(huoqiu) -- 火球
huoshen:addRelateSkill('yanbao') -- 炎爆
huoshen:addSkill(huozhong) -- 火种
-- 火之子
huozi:addSkill(konghuo) -- 控火
huozi:addSkill(konghuo_filter)
extension:insertRelatedSkills('konghuo', '#konghuo_filter')
huozi:addSkill(chuilian) -- 锤炼
huozi:addRelateSkill('huodun') -- 火盾
huozi:addRelateSkill('huoqiang') -- 火墙
-- 学神
xueshen:addSkill(haoxue) -- 好学
-- 战神
zhanshen:addSkill(zhan) -- 战
-- 武器大师
wuqidashi:addSkill(liannu) -- 连弩
wuqidashi:addSkill(cixiong) -- 雌雄
wuqidashi:addSkill(qinggang) -- 青钢
wuqidashi:addSkill(yanyue) -- 偃月
wuqidashi:addSkill(zhangba) -- 丈八
wuqidashi:addSkill(zhangba_emotion)
extension:insertRelatedSkills('zhangba', '#zhangba_emotion')
wuqidashi:addSkill(guanshi) -- 贯石
wuqidashi:addSkill(fangtian) -- 方天
wuqidashi:addSkill(qilin) -- 麒麟
wuqidashi:addSkill(hanbing) -- 寒冰
wuqidashi:addSkill(zhuque) -- 朱雀
wuqidashi:addSkill(guding) -- 古锭
wuqidashi:addSkill(duanzao) -- 锻造
wuqidashi:addSkill(duanzao_distance)
extension:insertRelatedSkills('duanzao', '#duanzao_distance')
-- 孙权
sunquan_s:addSkill(zhiheng_s)
sunquan_s:addSkill('jiuyuan')
-- 甘宁
ganning_s:addSkill(qixi_s)
ganning_r:addSkill(qixi_r)
-- 赵云
zhaoyun_s:addSkill(longdan_s)
zhaoyun_s:addSkill(longdan_draw)
extension:insertRelatedSkills('longdan_s', '#longdan_draw')
-- 陆逊
luxun_s:addSkill(qianxun_s)
luxun_s:addSkill(lianying_s)
-- 张飞
zhangfei_s:addSkill(paoxiao_s)
zhangfei_s:addSkill(paoxiao_count)
extension:insertRelatedSkills('paoxiao_s', '#paoxiao_count')
-- 华佗
huatuo_s:addSkill('jijiu')
huatuo_s:addSkill(yanshou)
-- 华佗
huatuo_r:addSkill(guagu_r)
huatuo_r:addSkill(liaoshang)
-- 关羽
guanyu_s:addSkill('wusheng')
guanyu_s:addSkill(wushen_s)

-- 翻译
sgs.LoadTranslationTable({
    ['gods'] = '众神',

    ['#Wake'] = '%from 的 “%arg”觉醒！',
    ['#Log'] = '>>> [DEBUG] %arg',

    -- 火神
    ['#huoshen'] = '火神',
    ['huoshen'] = '火神',

    ['huoqiu'] = '火球',
    [':huoqiu'] = '出牌阶段限一次，你可以弃置一张牌，并选择一名其他角色进行判定：若结果为红色，则你对其造成1点火焰伤害；若结果为黑色，则你摸一张牌。',

    ['yanbao'] = '炎爆',
    [':yanbao'] = '<font color="green"><b>出牌阶段限两次，</b></font>你可以弃置一张牌，并选择一名其他角色进行判定：若结果为♥，则你对其造成1点火焰伤害；若结果为♦，则你对其造成2次1点火焰伤害；若结果为黑色，则你摸一张牌。',

    ['huozhong'] = '火种',
    [':huozhong'] = '觉醒技，锁定技，当你首次使用火杀造成伤害后，你失去技能<b>“火球”</b>，并获得技能<b>“炎爆”</b>，然后你的火焰伤害永久+1',
    ['@huozhong'] = '火种',
    ['#HuoZhongDamage'] = '“%arg”效果被触发，造成火焰伤害 +1 点',

    ['~huoshen'] = '火……都是火……',

    -- 火之子
    ['#huozi'] = '火神之子',
    ['huozi'] = '火之子',

    ['konghuo'] = '控火',
    [':konghuo'] = '锁定技，你的普通【杀】视为【火杀】。你造成或受到的无属性伤害视为火焰伤害。',
    ['#KonghuoDamage'] = '%from 的 “%arg”触发，[<font color="yellow"><b>无属性</b></font>]伤害视为[<font color="yellow"><b>火属性</b></font>]伤害！',

    ['chuilian'] = '锤炼',
    [':chuilian'] = '觉醒技，当你的体力值为1或以下时，你恢复2点体力，然后获得技能<b>“火盾”</b>、<b>“火墙”</b>',

    ['huodun'] = '火盾',
    [':huodun'] = '锁定技，你每个回合受到的火焰伤害最多为1点。',
    ['@huodun'] = '火盾',
    ['#DunTrigger'] = '%from 的 “%arg”被触发，本次受到伤害为 %arg2 点',
    ['#DunAvoid'] = '%from 的 “%arg”被触发，免疫本次伤害',

    ['huoqiang'] = '火墙',
    [':huoqiang'] = '锁定技，其他角色与你的距离+2。',

    ['~huozi'] = '熄灭了',

    -- 学神
    ['#xueshen'] = '三好学生',
    ['xueshen'] = '学神',

    ['haoxue'] = '好学',
    [':haoxue'] = '每当你造成或受到1点伤害后，你可以获得对方一个技能。',
    ['$haoxue1'] = '学而时习之，不亦乐乎。',
    ['$haoxue2'] = '三人行必有我师焉！',
    ['~xueshen'] = '学不动了……',

    -- 战神
    ['#zhanshen'] = '战争之神',
    ['zhanshen'] = '战神',

    ['zhan'] = '战',
    [':zhan'] = '锁定技，每当你造成或受到1点伤害后，你与对方各摸一张牌，然后你展示你摸到的牌，若为♥你恢复1点体力，若为♦你增加1点体力上限。',
    ['~zhanshen'] = '虽死犹荣……',

    -- 武器大师
    ['#wuqidashi'] = '武器大师',
    ['wuqidashi'] = '武器大师',

    ['liannu'] = '连弩',
    [':liannu'] = '锁定技，你于出牌阶段内使用【杀】无次数限制。',

    ['cixiong'] = '雌雄',
    [':cixiong'] = '每当你指定异性角色为【杀】的目标后，你可以令其选择一项：弃置一张手牌，或令你摸一张牌。',

    ['qinggang'] = '青钢',
    [':qinggang'] = '锁定技，你的【杀】无视目标角色的防具。',

    ['yanyue'] = '偃月',
    [':yanyue'] = '每当你使用的【杀】被【闪】抵消后，你可以对该角色再使用一张【杀】。',

    ['zhangba'] = '丈八',
    [':zhangba'] = '你可以将两张手牌当【杀】使用或打出。',

    ['guanshi'] = '贯石',
    [':guanshi'] = '每当你使用的【杀】被【闪】抵消后，你可以弃置两张牌，则此【杀】继续造成伤害。',

    ['fangtian'] = '方天',
    [':fangtian'] = '锁定技，你使用最后的手牌【杀】可以额外选择至多两名目标。',

    ['qilin'] = '麒麟',
    [':qilin'] = '每当你使用【杀】对目标角色造成伤害时，你可以弃置其装备区内的一张坐骑牌。',
    ['qilin:dhorse'] = '+1坐骑',
    ['qilin:ohorse'] = '-1坐骑',

    ['hanbing'] = '寒冰',
    [':hanbing'] = '每当你使用【杀】对目标角色造成伤害时，若该角色有牌，你可以防止此伤害，然后依次弃置其两张牌。',

    ['zhuque'] = '朱雀',
    [':zhuque'] = '你可以将一张普通【杀】当火【杀】使用。',

    ['guding'] = '古锭',
    [':guding'] = '锁定技，每当你使用【杀】对目标角色造成伤害时，若该角色没有手牌，此伤害+1。',

    ['duanzao'] = '锻造',
    [':duanzao'] = '你可以将一张武器牌视为【铁索连环】使用或重铸。你的攻击范围为5。',

    -- 孙权
    ['#sunquan_s'] = '年轻的贤哲',
    ['sunquan_s'] = '孙权',

    ['zhiheng_s'] = '制衡',
    [':zhiheng_s'] = '出牌阶段限一次，你可以选择一名角色，令其弃置所有手牌，然后摸X张牌（X为你当前手牌数）。',
    ['$zhiheng_s1'] = '容我三思。',
    ['$zhiheng_s2'] = '且慢。',
    ['~sunquan_s'] = '父亲，大哥，仲谋愧矣……',

    -- 甘宁
    ['#ganning_s'] = '锦帆游侠',
    ['ganning_s'] = '甘宁',

    ['qixi_s'] = '奇袭',
    [':qixi_s'] = '每当你使用或打出一张黑色牌后，你可以视为使用一张无花色的【过河拆桥】。',
    ['@dummy-dismantlement'] = '请选择你使用【过河拆桥】的目标角色',
    ['$qixi_s1'] = '你用不了这么多了！',
    ['$qixi_s2'] = '弟兄们，准备动手！',
    ['$qixi_s3'] = '接招吧！',
    ['~ganning_s'] = '别管我……继续杀……',

    -- 甘宁
    ['#ganning_r'] = '锦帆游侠',
    ['ganning_r'] = '甘宁',

    ['qixi_r'] = '奇袭',
    [':qixi_r'] = '出牌阶段限一次，你可以选择一名角色，获得其一张牌。',
    ['$qixi_r1'] = '你用不了这么多了！',
    ['$qixi_r2'] = '弟兄们，准备动手！',
    ['$qixi_r3'] = '接招吧！',
    ['~ganning_r'] = '别管我……继续杀……',

    -- 赵云
    ['#zhaoyun_s'] = '虎威将军',
    ['zhaoyun_s'] = '赵云',

    ['longdan_s'] = '龙胆',
    [':longdan_s'] = '你可以将一张【杀】/【闪】、【酒】/【桃】、【南蛮入侵】/【万箭齐发】、【过河拆桥】/【顺手牵羊】互相视为使用或打出；<br/>你可以将一张装备牌视为【铁索连环】使用或重铸。你发动此技能使用牌时摸一张牌。',
    ['$longdan_s1'] = '龙威虎胆，斩敌破阵！',
    ['$longdan_s2'] = '进退自如，游刃有余！',
    ['$longdan_s3'] = '能进能退，乃真正法器！',
    ['$longdan_s4'] = '吾乃常山赵子龙也！',
    ['~zhaoyun_s'] = '这，就是失败的滋味吗？',

    -- 张飞
    ['#zhangfei_s'] = '万夫不当',
    ['zhangfei_s'] = '张飞',

    ['paoxiao_s'] = '咆哮',
    [':paoxiao_s'] = '锁定技，出牌阶段，你可以额外使用4张【杀】；每当你使用或打出一张【杀】时，你摸1张牌。',
    ['$paoxiao_s1'] = '喝啊~~~',
    ['$paoxiao_s2'] = '今必斩汝马下！',
    ['$paoxiao_s3'] = '燕人张飞在此！',
    ['~zhangfei_s'] = '实在是杀不动了……',

    -- 陆逊
    ['#luxun_s'] = '儒生雄才',
    ['luxun_s'] = '陆逊',

    ['qianxun_s'] = '谦逊',
    [':qianxun_s'] = '锁定技，你不能被选择为【顺手牵羊】/【乐不思蜀】/【兵粮寸断】的目标。',

    ['lianying_s'] = '连营',
    [':lianying_s'] = '每当你失去手牌后，若你的手牌数不足2张，你可以将手牌补至2张。',

    ['$qianxun_s1'] = '儒生脱尘，不为贪逸淫乐之事。',
    ['$qianxun_s2'] = '谦谦君子，不饮盗泉之水。',
    ['$lianying_s1'] = '失之淡然，得之坦然',
    ['$lianying_s2'] = '生生不息，源源不绝',
    ['$lianying_s3'] = '旧的不去，新的不来。',

    ['~luxun_s'] = '我还是太年轻了……',

    -- 华佗
    ['#huatuo_s'] = '神医',
    ['huatuo_s'] = '华佗',

    ['yanshou'] = '延寿',
    [':yanshou'] = '锁定技，当你于回合外使用【桃】时，目标增加1点体力上限(每个角色限一次)。然后你摸一张牌并展示，如果为红色牌，每当你的回合结束时你摸一张牌(最多摸2张牌)。',
    ['$yanshou1'] = '越老越要补啊。',
    ['$yanshou2'] = '早睡早起，方能养生。',
    ['@yanshou'] = '延寿',
    ['@yanshou_max_hp'] = '延寿体力上限',

    ['~huatuo_s'] = '医者……不能自医啊……',

    -- 华佗
    ['#huatuo_r'] = '神医',
    ['huatuo_r'] = '华佗',

    ['guagu_r'] = '刮骨',
    [':guagu_r'] = '锁定技，每当你累计受到2点伤害，你增加1点体力上限(最多增加4点体力上限)。游戏开始时你受到1点伤害。',
    ['$guagu_r1'] = '病入膏肓，需下猛药。',
    ['@guagu_r'] = '刮骨',
    ['@guagu_r_max_hp'] = '刮骨体力上限',

    ['liaoshang'] = '疗伤',
    [':liaoshang'] = '锁定技，每当你累计使用或打出2张红色牌，你恢复1点体力。',
    ['$liaoshang1'] = '早睡早起，方能养生。',
    ['@liaoshang'] = '疗伤',

    ['~huatuo_r'] = '医者……不能自医啊……',

    -- 关羽
    ['#guanyu_s'] = '美髯公',
    ['guanyu_s'] = '关羽',

    ['wushen_s'] = '武神',
    [':wushen_s'] = '锁定技，每当你使用或打出一张红色牌，你摸1张牌。',
    ['$wushen_s1'] = '关羽在此，尔等受死！',

    ['~guanyu_s'] = '什么？此地名叫麦城？',
})

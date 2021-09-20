module('extensions.gods', package.seeall)
extension = sgs.Package('gods')

huoshen = sgs.General(extension, 'huoshen', 'god', 4, false)
huozi = sgs.General(extension, 'huozi', 'god', 4)
xueshen = sgs.General(extension, 'xueshen', 'god', 5)

sunquan_sc = sgs.General(extension, 'sunquan_sc$', 'wu', 4)
sunquan_sh = sgs.General(extension, 'sunquan_sh$', 'wu', 4)
ganning_s = sgs.General(extension, 'ganning_s', 'wu', 4)
luxun_s = sgs.General(extension, 'luxun_s', 'wu', 3)
zhaoyun_s = sgs.General(extension, 'zhaoyun_s', 'shu', 4)

function sendWakeLog(player, name)
    local log = sgs.LogMessage()
    log.type = '#Wake'
    log.from = player
    log.arg = name
    player:getRoom():sendLog(log)
end

function sendLog(room, arg)
    local log = sgs.LogMessage()
    log.type = '#Log'
    log.arg = arg
    room:sendLog(log)
end

-- 火种额外获得标记数
function getExtraHuozhong(player)
    return math.floor(player:getMark('@huoqiu') / 4)
end
-- 火球术额外伤害次数
function getExtraHuoqiu(player)
    if not player:hasSkill(huozhong:objectName()) then
        return 0
    end
    return math.floor(player:getMark('@huoqiu') / 4)
end
huozhong = sgs.CreateTriggerSkill({
    name = 'huozhong',
    frequency = sgs.Skill_Compulsory,
    events = { sgs.EventPhaseStart },
    on_trigger = function(self, _, player)
        local can_trigger = player:isAlive()
            and player:hasSkill(self:objectName())
            and player:getPhase() == sgs.Player_Start
        if not can_trigger then
            return
        end
        local count = 2 + getExtraHuozhong(player)
        player:gainMark('@huozhong', count)
    end
})
huoqiuCard = sgs.CreateSkillCard({
    name = 'huoqiu',
    on_effect = function(self, effect)
        local from = effect.from
        local to = effect.to
        local room = to:getRoom()
        from:loseMark('@huozhong', 2)
        local judge = CreateJudge({
            pattern = '.|red',
            reason = self:objectName(),
            who = to,
        })
        room:judge(judge)
        if judge:isBad() then
            local damage = CreateDamage({
                damage = 1,
                from = from,
                to = to,
                nature = sgs.DamageStruct_Fire,
            })
            local count = 1 + getExtraHuoqiu(from)
            if count > 1 then
                local log = sgs.LogMessage()
                log.type = '#HuoQiuDamage'
                log.arg = huozhong:objectName()
                log.arg2 = ('%d'):format(count - 1)
                room:sendLog(log)
            end
            for i = 1, count do
                room:damage(damage)
            end
        elseif from:hasSkill(huozhong:objectName()) then
            from:gainMark('@huoqiu')
        end
    end,
})
huoqiu = CreateViewAsSkill({
    name = 'huoqiu',
    card = huoqiuCard,
    markName = '@huozhong',
    mark = 2,
})
zhire = sgs.CreateTriggerSkill({
    name = 'zhire',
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
                local count = from:getMark('@zhire')
                if count > 0 then
                    damage.damage = damage.damage + count
                    data:setValue(damage)
                    room:broadcastSkillInvoke(self:objectName())
                    local log = sgs.LogMessage()
                    log.type = '#ZhireDamage'
                    log.arg = self:objectName()
                    log.arg2 = ('%d'):format(count)
                    room:sendLog(log)
                end
            end
        elseif event == sgs.Damage then
            if damage.card and damage.card:isKindOf('FireSlash') then
                local count = player:getMark('#zhire') + 1
                if count == 1 then
                    room:setPlayerMark(player, '#zhire', 0)
                    from:gainMark('@zhire')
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
        return to_select:isKindOf('Slash') and not (to_select:isKindOf('FireSlash') and to_select:isRed())
    end,
    view_as = function(self, card)
        local suit = card:getSuit()
        if suit == sgs.Card_Spade then
            suit = sgs.Card_Heart
        elseif suit == sgs.Card_Club then
            suit = sgs.Card_Diamond
        end
        local fireSlash = sgs.Sanguosha:cloneCard('fire_slash', suit, card:getNumber())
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
    name = 'qianchuibailian',
    frequency = sgs.Skill_Wake,
    events = { sgs.EventPhaseStart, sgs.Damaged },
    priority = -1,
    on_trigger = function(self, event, player, data)
        if event == sgs.EventPhaseStart then
            if player:isAlive()
                and player:hasSkill(self:objectName())
                and player:getPhase() == sgs.Player_Start
                and player:getMark('qianchuibailian') == 0 then
                player:getRoom():setPlayerMark(player, '#qianchuibailian', 0)
            end
        elseif event == sgs.Damaged then
            if not player:isAlive()
                or not player:hasSkill(self:objectName())
                or player:getMark('qianchuibailian') > 0 then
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
                local recover = sgs.RecoverStruct()
                recover.recover = 1
                recover.who = player
                room:recover(player, recover)
                room:changeMaxHpForAwakenSkill(player)
                room:acquireSkill(player, 'shengdun')
            else
                room:setPlayerMark(player, '#qianchuibailian', count + damage.damage)
            end
        end
    end,
})
haoxue = sgs.CreateTriggerSkill({
    name = 'haoxue',
    frequency = sgs.Skill_Frequent,
    events = { sgs.Damaged },
    on_trigger = function(self, event, player, data)
        local damage = data:toDamage()
        local from = damage.from
        if not from then
            return false
        end
        local room = player:getRoom()
        local exists_skills = {}
        for _, skill in sgs.qlist(player:getVisibleSkillList()) do
            exists_skills[skill:objectName()] = true
        end
        local new_skills = {}
        for _, skill in sgs.qlist(from:getVisibleSkillList()) do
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
})

zhiheng_scCard = sgs.CreateSkillCard({
    name = 'zhiheng_sc',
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
            to:drawCards(n, zhiheng_sc:objectName())
        end
    end,
})
zhiheng_shCard = sgs.CreateSkillCard({
    name = 'zhiheng_sh',
    filter = function(self, targets, to_select, player)
        return #targets < 1 and to_select:getHp() ~= player:getHp()
    end,
    on_effect = function(self, effect)
        local from = effect.from
        local to = effect.to
        local room = from:getRoom()
        local n = from:getHp()
        if to:getHp() > n then
            room:loseHp(to, to:getHp() - n)
        else
            if to:getMaxHp() < n then
                room:setPlayerProperty(to, 'maxhp', sgs.QVariant(n))
            end
            local recover = sgs.RecoverStruct()
            recover.recover = n - to:getHp()
            recover.who = from
            room:recover(to, recover)
        end
    end,
})
zhiheng_sc = CreateViewAsSkill({
    name = 'zhiheng_sc',
    card = zhiheng_scCard,
    useTimes = 2,
})
zhiheng_sh = CreateViewAsSkill({
    name = 'zhiheng_sh',
    card = zhiheng_shCard,
    useTimes = 2,
})
qixi_s = sgs.CreateTriggerSkill({
    name = 'qixi_s',
    frequency = sgs.Skill_Compulsory,
    events = { sgs.CardsMoveOneTime },
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local move = data:toMoveOneTime()
        if not move.from or move.from:objectName() ~= player:objectName() then
            return
        end
        if move.to
            and move.to:objectName() == player:objectName()
            and move.to_place == sgs.Player_PlaceEquip then
            return
        end
        for i = 0, move.card_ids:length() - 1 do
            local card_id = move.card_ids:at(i)
            local from_place = move.from_places:at(i)
            local card = sgs.Sanguosha:getCard(card_id)
            if from_place == sgs.Player_PlaceHand and card:isBlack() then
                local targets = sgs.SPlayerList()
                for _, p in sgs.qlist(room:getOtherPlayers(player)) do
                    if p:getCardCount(true, true) > 0 then
                        targets:append(p)
                    end
                end
                local target = room:askForPlayerChosen(player, targets, self:objectName(), '@dummy-dismantlement', true)
                if target then
                    local dismantlement = sgs.Sanguosha:cloneCard('dismantlement', sgs.Card_NoSuit, 0)
                    dismantlement:setSkillName(self:objectName())
                    local use = sgs.CardUseStruct()
                    use.from = player
                    use.to:append(target)
                    use.card = dismantlement
                    room:useCard(use)
                end
            end
        end
    end
})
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
        vs_card:addSubcard(card)
        vs_card:setSkillName(self:objectName())
        return vs_card
    end
})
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
lianying_s = sgs.CreateTriggerSkill({
    name = 'lianying_s',
    frequency = sgs.Skill_Compulsory,
    events = { sgs.CardsMoveOneTime },
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local move = data:toMoveOneTime()
        if move.from
            and move.from:objectName() == player:objectName()
            and move.from_places:contains(sgs.Player_PlaceHand) then
            local handcardNum = player:getHandcardNum()
            if handcardNum < 2 then
                room:broadcastSkillInvoke(self:objectName())
                player:drawCards(2 - handcardNum, self:objectName())
            end
        end
    end
})

huoshen:addSkill(huozhong)
huoshen:addSkill(huoqiu)
huoshen:addSkill(zhire)
huozi:addSkill(konghuo)
huozi:addSkill(huodun)
huozi:addSkill(qianchuibailian)
huozi:addRelateSkill('shengdun')
xueshen:addSkill(haoxue)

sunquan_sc:addSkill(zhiheng_sc)
sunquan_sc:addSkill('jiuyuan')
sunquan_sh:addSkill(zhiheng_sh)
sunquan_sh:addSkill('jiuyuan')
ganning_s:addSkill(qixi_s)
zhaoyun_s:addSkill(longdan_s)
luxun_s:addSkill(qianxun_s)
luxun_s:addSkill(lianying_s)

local skills = sgs.SkillList()
if not sgs.Sanguosha:getSkill('shengdun') then
    skills:append(shengdun)
end
sgs.Sanguosha:addSkills(skills)

sgs.LoadTranslationTable({
    ['gods'] = '众神',

    -- 火神
    ['#huoshen'] = '火神',
    ['huoshen'] = '火神',

    ['huozhong'] = '火种',
    [':huozhong'] = '锁定技。<br/>回合开始时，获得2枚<b>【火种】</b>标记。<br/>【火球术】每失败4次，回合开始时获得<b>【火种】</b>标记+1，【火球术】造成伤害的次数永久+1',
    ['@huozhong'] = '火种',

    ['huoqiu'] = '火球术',
    [':huoqiu'] = '阶段技。<br/>出牌阶段可以消耗2枚<b>【火种】</b>标记，选择一名其他角色进行判定，若为红色，则对其造成1次1点火焰伤害。',
    ['@huoqiu'] = '火球',
    ['#HuoQiuDamage'] = '【%arg】效果被触发，造成火焰伤害 +%arg2 次',

    ['zhire'] = '炙热',
    [':zhire'] = '锁定技。<br/>每当你使用火杀造成1次伤害，你的火焰伤害永久+1。',
    ['@zhire'] = '炙热',
    ['#ZhireDamage'] = '【%arg】效果被触发，造成火焰伤害 +%arg2 点',

    -- 火之子
    ['#huozi'] = '火神之子',
    ['huozi'] = '火之子',

    ['konghuo'] = '控火',
    [':konghuo'] = '锁定技。<br/>你的【杀】视为红色【火杀】（♠视为♥、♣视为♦）。',

    ['huodun'] = '火盾',
    [':huodun'] = '锁定技。<br/>每个回合受到的火焰伤害最多为1点。',
    ['@huodun'] = '火盾',

    ['shengdun'] = '圣盾',
    [':shengdun'] = '锁定技。<br/>每个回合受到的伤害最多为2点。',
    ['@shengdun'] = '圣盾',

    ['#DunTrigger'] = '%from 的 【%arg】被触发，本次受到伤害为 %arg2 点',
    ['#DunAvoid'] = '%from 的 【%arg】被触发，免疫本次伤害',

    ['qianchuibailian'] = '千锤百炼',
    [':qianchuibailian'] = '觉醒技。<br/>在一个回合内，累计受到不少于3点伤害后，你恢复一点体力，失去1点体力上限，然后获得技能<b>【圣盾】</b>',

    ['#Wake'] = '%from 的 【%arg】觉醒！',
    ['#Log'] = '>>> [DEBUG] %arg',

    -- 学神
    ['#xueshen'] = '三好学生',
    ['xueshen'] = '学神',

    ['haoxue'] = '好学',
    [':haoxue'] = '每当你受到伤害后，你可以获得伤害来源的一个技能。',
    ['$haoxue1'] = '学而时习之，不亦乐乎。',
    ['$haoxue2'] = '三人行必有我师焉！',
    ['~xueshen'] = '学不动了……',

    -- 孙权
    ['#sunquan_sc'] = '年轻的贤哲',
    ['sunquan_sc'] = '孙权',

    ['zhiheng_sc'] = '制衡',
    [':zhiheng_sc'] = '<b>出牌阶段限两次，</b><br/>选择一名角色，令其弃置所有手牌，然后摸X张牌。X为你当前手牌数。',
    ['$zhiheng_sc1'] = '容我三思。',
    ['$zhiheng_sc2'] = '且慢。',
    ['~sunquan_sc'] = '父亲，大哥，仲谋愧矣……',

    -- 孙权
    ['sunquan_sh'] = '孙权',
    ['#sunquan_sh'] = '年轻的贤哲',

    ['zhiheng_sh'] = '制衡',
    [':zhiheng_sh'] = '<b>出牌阶段限两次，</b><br/>选择一名其他角色，令其体力恢复或流失至X（若体力上限少于X，需要恢复体力上限至X）。X为你当前体力值。',
    ['$zhiheng_sh1'] = '容我三思。',
    ['$zhiheng_sh2'] = '且慢。',
    ['~sunquan_sh'] = '父亲，大哥，仲谋愧矣……',

    -- 甘宁
    ['#ganning_s'] = '锦帆游侠',
    ['ganning_s'] = '甘宁',

    ['qixi_s'] = '奇袭',
    [':qixi_s'] = '锁定技。<br/>每当你失去一张黑色手牌后，你可以视为使用一张【过河拆桥】。',
    ['@dummy-dismantlement'] = '请选择你使用【过河拆桥】的目标角色',
    ['$qixi_s1'] = '你用不了这么多了！',
    ['$qixi_s2'] = '弟兄们，准备动手！',
    ['$qixi_s3'] = '接招吧！',
    ['$qixi_s4'] = '你的牌太多了！',
    ['~ganning_s'] = '别管我……继续杀……',

    -- 赵云
    ['#zhaoyun_s'] = '虎威将军',
    ['zhaoyun_s'] = '赵云',

    ['longdan_s'] = '龙胆',
    [':longdan_s'] = '你可以将一张【杀】/【闪】、【酒】/【桃】、【南蛮入侵】/【万箭齐发】、【过河拆桥】/【顺手牵羊】互相视为使用或打出；<br/>你可以将一张装备牌视为【铁索连环】使用或打出。',
    ['$longdan_s1'] = '龙威虎胆，斩敌破阵！',
    ['$longdan_s2'] = '进退自如，游刃有余！',
    ['$longdan_s3'] = '能进能退，乃真正法器！',
    ['$longdan_s4'] = '吾乃常山赵子龙也！',
    ['~zhaoyun_s'] = '这，就是失败的滋味吗？',

    -- 陆逊
    ['#luxun_s'] = '儒生雄才',
    ['luxun_s'] = '陆逊',

    ['qianxun_s'] = '谦逊',
    [':qianxun_s'] = '锁定技。你不能被选择为【顺手牵羊】/【乐不思蜀】/【兵粮寸断】的目标。',

    ['lianying_s'] = '连营',
    [':lianying_s'] = '锁定技。每当你失去手牌后，若手牌数不足2张，将手牌补至2张。',

    ['$qianxun_s1'] = '儒生脱尘，不为贪逸淫乐之事。',
    ['$qianxun_s2'] = '谦谦君子，不饮盗泉之水。',
    ['$lianying_s1'] = '失之淡然，得之坦然',
    ['$lianying_s2'] = '生生不息，源源不绝',
    ['$lianying_s3'] = '旧的不去，新的不来。',

    ['~luxun_s'] = '我还是太年轻了……',
})

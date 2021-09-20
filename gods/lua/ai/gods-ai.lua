-- 火球术
local huoqiu_skill = {}
huoqiu_skill.name = 'huoqiu'
table.insert(sgs.ai_skills, huoqiu_skill)
huoqiu_skill.getTurnUseCard = function(self)
    if self.player:getMark('@huozhong') >= 2 then
        local card = sgs.Card_Parse('#huoqiu:.:')
        assert(card)
        return card
    end
end
sgs.ai_skill_use_func['#huoqiu'] = function(card, use, self)
    if #self.enemies == 0 then
        return
    end
    if use.to then
        self:sort(self.enemies)
        use.to:append(self.enemies[1])
    end
    use.card = card
end
sgs.ai_use_value['huoqiu'] = 10
sgs.ai_use_priority['huoqiu'] = 10
sgs.ai_card_intention['huoqiu'] = 80
sgs.dynamic_value.damage_card['#huoqiu'] = true

-- 火盾
function huodun_damage_effect(self, to, nature, from)
    if to:getMark('@huodun') > 0 and to:hasSkill('huodun') and nature == sgs.DamageStruct_Fire then
        return false
    end
    return true
end
table.insert(sgs.ai_damage_effect, huodun_damage_effect)
-- 圣盾
function shengdun_damage_effect(self, to, nature, from)
    if to:getMark('@shengdun') > 1 and to:hasSkill('shengdun') then
        return false
    end
    return true
end
table.insert(sgs.ai_damage_effect, shengdun_damage_effect)

-- 好学
sgs.ai_skill_choice['haoxue'] = function(self, choices, data)
    local choice_table = choices:split('+')
    local black_table = {
        'benghuai',
        'baoling',
        'shiyong',
        'kurou',
        'taoluan',
        'huisheng',
        'wushen',
        'mobilejinjiu',
        'jinjiu',
        'spjili',
        'wumou',
        'lilyu',
        'tenyearyaowu',
        'yaowu',
        'shiyong',
        'tenyearchouhai',
        'ranshang',
        'wuyan',
        'noswuyan',
        'jueqing',
        'sizhan',
        'shenli',
    }
    for _, choice in ipairs(choice_table) do
        if not table.contains(black_table, choice) then
            return choice
        end
    end
    return choice_table[1]
end

-- 手牌制衡
local zhiheng_sc_skill = {}
zhiheng_sc_skill.name = 'zhiheng_sc'
table.insert(sgs.ai_skills, zhiheng_sc_skill)
zhiheng_sc_skill.getTurnUseCard = function(self)
    if self.player:usedTimes('#zhiheng_sc') < 2 then
        local card = sgs.Card_Parse('#zhiheng_sc:.:')
        assert(card)
        return card
    end
end
function getDiff(player, drawNum)
    local discardNum = player:getHandcardNum()
    local d = drawNum - discardNum
    local modify = {
        lianying = discardNum,
        sijian = 1,
        noslianying = 1,
        beifa = 1,
        lianying_s = 2,
        tuntian = 0.75,
        mobiletuntian = 0.75,
    }
    for skill_name, m in pairs(modify) do
        if player:hasSkill(skill_name) then
            d = d + m
        end
    end
    return d
end
sgs.ai_skill_use_func['#zhiheng_sc'] = function(card, use, self)
    if use.to then
        local to
        local diff = 0
        local handcardNum = self.player:getHandcardNum()
        for _, friend in ipairs(self.friends) do
            local d = getDiff(friend, handcardNum)
            if d >= diff then
                diff = d
                to = friend
            end
        end
        for _, enemy in ipairs(self.enemies) do
            local d = getDiff(enemy, handcardNum)
            if -d > diff then
                diff = -d
                to = enemy
            end
        end
        to = to or self.player
        if to:getHandcardNum() == 0 and self.player:getHandcardNum() == 0 then
            return
        end
        use.to:append(to)
    end
    use.card = card
end
sgs.ai_use_value['zhiheng_sc'] = 10
sgs.ai_use_priority['zhiheng_sc'] = 10
sgs.ai_card_intention['zhiheng_sc'] = function(self, card, from, tos, source)
    local handcardNum = from:getHandcardNum()
    for _, to in ipairs(tos) do
        local diff = getDiff(to, handcardNum)
        local intention
        if diff > 0 then
            sgs.updateIntention(from, to, -100, card)
        elseif diff <= -1 then
            sgs.updateIntention(from, to, 100, card)
        end
    end
end

-- 血量制衡
local zhiheng_sh_skill = {}
zhiheng_sh_skill.name = 'zhiheng_sh'
table.insert(sgs.ai_skills, zhiheng_sh_skill)
zhiheng_sh_skill.getTurnUseCard = function(self)
    if self.player:usedTimes('#zhiheng_sh') < 2 then
        local card = sgs.Card_Parse('#zhiheng_sh:.:')
        assert(card)
        return card
    end
end
sgs.ai_skill_use_func['#zhiheng_sh'] = function(card, use, self)
    local to
    local diff = 0
    local hp = self.player:getHp()
    for _, friend in ipairs(self.friends) do
        local d = hp - friend:getHp()
        if d > diff then
            diff = d
            to = friend
        end
    end
    for _, enemy in ipairs(self.enemies) do
        local d = hp - enemy:getHp()
        if -d > diff then
            diff = -d
            to = enemy
        end
    end
    if not to then
        return
    end
    if use.to then
        use.to:append(to)
    end
    use.card = card
end
sgs.ai_use_value['zhiheng_sh'] = 10
sgs.ai_use_priority['zhiheng_sh'] = 10
sgs.ai_card_intention['zhiheng_sh'] = function(self, card, from, tos, source)
    local hp = from:getHp()
    for _, to in ipairs(tos) do
        local diff = hp - to:getHp()
        if diff > 0 then
            sgs.updateIntention(from, to, -100, card)
        elseif diff < 0 then
            sgs.updateIntention(from, to, 100, card)
        end
    end
end

-- 奇袭
sgs.ai_skill_playerchosen['qixi_s'] = function(self, targets)
    local target_table = sgs.QList2Table(targets)
    local dismantlement = sgs.Sanguosha:cloneCard('dismantlement', sgs.Card_NoSuit, 0)
    dismantlement:setSkillName('qixi_s')
    local dummy_use = {
        isDummy = true,
        to = sgs.SPlayerList(),
        current_targets = target_table,
    }
    self:useCardSnatchOrDismantlement(dismantlement, dummy_use)
    if dummy_use.card and dummy_use.to:length() > 0 then
        return dummy_use.to:first()
    end
    self:sort(target_table)
    for _, p in ipairs(target_table) do
        if self:isEnemy(p) then
            return p
        end
    end
end

-- 龙胆
local longdan_s_skill = {}
longdan_s_skill.name = 'longdan_s'
table.insert(sgs.ai_skills, longdan_s_skill)
longdan_s_skill.getTurnUseCard = function(self)
    local cards = self.player:getCards('h')
    cards = sgs.QList2Table(cards)
    self:sortByUseValue(cards, true)

    local need_peach = self.player:getMaxHp() > self.player:getHp() and (
        self.player:getHp() < 3 or self.player:getHp() < self.player:getHandcardNum()
    )
    function can_snatch(card)
        local snatch = sgs.Sanguosha:cloneCard('snatch', card:getSuit(), card:getNumber())
        for _, enemy in ipairs(self.enemies) do
            if self:hasTrickEffective(snatch, enemy)
                and self.player:distanceTo(enemy) == 1 then
                return true
            end
        end
    end
    function need_equip(card)
        if card:isKindOf('Weapon') and self.player:getWeapon() then
            return false
        end
        if card:isKindOf('Armor') and self.player:getArmor() then
            return false
        end
        if card:isKindOf('DefensiveHorse') and self.player:getDefensiveHorse() then
            return false
        end
        if card:isKindOf('OffensiveHorse') and self.player:getOffensiveHorse() then
            return false
        end
        return true
    end

    for _, card in ipairs(cards) do
        local card_name
        if card:isKindOf('Jink') then
            card_name = 'slash'
        elseif card:isKindOf('Analeptic') then
            if need_peach then
                card_name = 'peach'
            end
        elseif card:isKindOf('Peach') then
            if not need_peach then
                card_name = 'analeptic'
            end
        elseif card:isKindOf('SavageAssault') then
            card_name = 'archery_attack'
        elseif card:isKindOf('ArcheryAttack') then
            card_name = 'savage_assault'
        elseif card:isKindOf('Snatch') then
            if not can_snatch(card) then
                card_name = 'dismantlement'
            end
        elseif card:isKindOf('Dismantlement') then
            if can_snatch(card) then
                card_name = 'snatch'
            end
        elseif card:isKindOf('EquipCard') then
            if not need_equip(card) then
                card_name = 'iron_chain'
            end
        end
        if card_name ~= nil then
            local suit = card:getSuitString()
            local number = card:getNumberString()
            local card_id = card:getEffectiveId()
            local card_str = ('%s:longdan_s[%s:%s]=%d'):format(card_name, suit, number, card_id)
            local vs_card = sgs.Card_Parse(card_str)
            assert(vs_card)
            return vs_card
        end
    end
end

sgs.ai_view_as.longdan_s = function(card, player, card_place)
    if card_place ~= sgs.Player_PlaceHand then
        return
    end
    local card_name
    if card:isKindOf('Jink') then
        card_name = 'slash'
    elseif card:isKindOf('Slash') then
        card_name = 'jink'
    elseif card:isKindOf('Analeptic') then
        card_name = 'peach'
    elseif card:isKindOf('Peach') then
        card_name = 'analeptic'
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
    end
    if not card_name then
        return
    end
    local suit = card:getSuitString()
    local number = card:getNumberString()
    local card_id = card:getEffectiveId()
    return ('%s:longdan[%s:%s]=%d'):format(card_name, suit, number, card_id)
end

-- 连营
local getLeastHandcardNum = SmartAI.getLeastHandcardNum
function SmartAI:getLeastHandcardNum(player)
    local least = getLeastHandcardNum(self, player)
    if player:hasSkill('lianying_s') then
        if least < 2 then
            least = 2
        end
    end
    return least
end

local s,id=GetID()
function s.initial_effect(c)
	-- EFECTO MAESTRO: Se ejecuta automáticamente al inicio del duelo (antes del primer robo)
	local e1=Effect.CreateEffect(c)
	e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE+EFFECT_FLAG_UNCOPYABLE+EFFECT_FLAG_SET_AVAILABLE)
	e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e1:SetCode(EVENT_STARTUP) -- Se ejecuta antes de repartir la mano inicial en EDOPro
	e1:SetRange(LOCATION_DECK+LOCATION_HAND)
	e1:SetCountLimit(1,id,EFFECT_COUNT_CODE_OATH)
	e1:SetCondition(s.autoskillcon)
	e1:SetOperation(s.autoskillop)
	c:RegisterEffect(e1)
end

s.listed_names={10000090,10000010}
s.listed_series={SET_SUN_GOD}

function s.autoskillcon(e,tp,eg,ep,ev,re,r,rp)
	return Duel.GetFlagEffect(tp,id)==0
end

function s.autoskillop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	if Duel.GetFlagEffect(tp,id)>0 then return end
	Duel.RegisterFlagEffect(tp,id,0,0,1)
	
	-- Si la Skill alcanzó a entrar a tu mano inicial, la sacamos al limbo ANTES de seguir y reponemos 1 carta
	local in_hand=c:IsLocation(LOCATION_HAND)
	if c then
		c:ResetEffect(id,RESET_COPY)
		Duel.SendtoDeck(c,tp,-2,REASON_RULE)
		if in_hand then
			Duel.Draw(tp,1,REASON_RULE)
		end
	end

	Duel.Hint(HINT_CARD,0,id)
	
	-- Dos opciones en pantalla: 0 = Añadir al Deck, 1 = Enviar al Cementerio
	local op=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
	local token=Duel.CreateToken(tp,10000090)
	if token then
		if op==0 then
			Duel.SendtoDeck(token,tp,SEQ_DECKBOTTOM,REASON_RULE)
			Duel.ShuffleDeck(tp)
		else
			Duel.SendtoGrave(token,REASON_RULE)
		end
	end
	
	-- Restricción permanente de Invocaciones Especiales desde el Cementerio
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,2))
	e1:SetType(EFFECT_TYPE_FIELD)
	e1:SetProperty(EFFECT_FLAG_PLAYER_TARGET+EFFECT_FLAG_CLIENT_HINT)
	e1:SetCode(EFFECT_CANNOT_SPECIAL_SUMMON)
	e1:SetTargetRange(1,0)
	e1:SetTarget(s.splimit)
	Duel.RegisterEffect(e1,tp)

	-- Watcher permanente: inyecta Quick Effect al entrar 10000090
	local e_watch=Effect.CreateEffect(c)
	e_watch:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e_watch:SetCode(EVENT_ADJUST)
	e_watch:SetOperation(s.attachop)
	Duel.RegisterEffect(e_watch,tp)

	e:Reset()
end

function s.attachop(e,tp,eg,ep,ev,re,r,rp)
	local g=Duel.GetMatchingGroup(function(tc)
		return tc:IsFaceup() and tc:IsCode(10000090) and tc:GetFlagEffect(id)==0
	end,tp,LOCATION_MZONE,0,nil)
	for tc in aux.Next(g) do
		tc:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD,0,1)
		local eq=Effect.CreateEffect(tc)
		eq:SetDescription(aux.Stringid(id,3))
		eq:SetCategory(CATEGORY_TOGRAVE)
		eq:SetType(EFFECT_TYPE_QUICK_O)
		eq:SetCode(EVENT_FREE_CHAIN)
		eq:SetProperty(EFFECT_FLAG_CARD_TARGET)
		eq:SetRange(LOCATION_MZONE)
		eq:SetCost(s.tgcost)
		eq:SetTarget(s.tgtg)
		eq:SetOperation(s.tgop)
		eq:SetReset(RESET_EVENT|RESETS_STANDARD)
		tc:RegisterEffect(eq,true)
	end
end

function s.tgcost(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.CheckLPCost(tp,1000) end
	Duel.PayLPCost(tp,1000)
end

function s.tgtg(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	local c=e:GetHandler()
	if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc~=c end
	if chk==0 then return Duel.IsExistingTarget(Card.IsAbleToGrave,tp,LOCATION_MZONE,LOCATION_MZONE,1,c) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TOGRAVE)
	local g=Duel.SelectTarget(tp,Card.IsAbleToGrave,tp,LOCATION_MZONE,LOCATION_MZONE,1,1,c)
	Duel.SetOperationInfo(0,CATEGORY_TOGRAVE,g,1,0,0)
end

function s.tgop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local tc=Duel.GetFirstTarget()
	if not tc or not tc:IsRelateToEffect(e) then return end
	local prev_prop=e:GetProperty()
	e:SetProperty(prev_prop|EFFECT_FLAG_IGNORE_IMMUNE)
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_DISABLE)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD|RESET_CHAIN)
	tc:RegisterEffect(e1,true)
	local e2=e1:Clone()
	e2:SetCode(EFFECT_DISABLE_EFFECT)
	tc:RegisterEffect(e2,true)
	Duel.AdjustInstantly(c)
	Duel.SendtoGrave(tc,REASON_EFFECT)
	e:SetProperty(prev_prop)
end

function s.splimit(e,c,sump,sumtype,sumpos,targetp,se)
	if not c:IsLocation(LOCATION_GRAVE) then return false end
	return not (c:IsSetCard(SET_SUN_GOD) or c:ListsCode(10000010) or c:IsCode(10000010,10000090))
end
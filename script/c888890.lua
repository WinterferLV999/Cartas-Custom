local s,id=GetID()
function s.initial_effect(c)
	--Quick Effect: Discard this card from your hand; gain 1000 LP, also while you control a "The Winged Dragon of Ra" monster, you take no effect damage.
	local e1=Effect.CreateEffect(c)
	e1:SetDescription(aux.Stringid(id,0))
	e1:SetCategory(CATEGORY_RECOVER)
	e1:SetType(EFFECT_TYPE_QUICK_O)
	e1:SetCode(EVENT_FREE_CHAIN)
	e1:SetRange(LOCATION_HAND)
	e1:SetCountLimit(1,id)
	e1:SetCondition(s.damcon)
	e1:SetCost(Cost.SelfDiscard)
	e1:SetTarget(s.damtg)
	e1:SetOperation(s.damop)
	c:RegisterEffect(e1)
end

s.listed_series={SET_THE_WINGED_DRAGON_OF_RA}

function s.rafilter(c)
	return c:IsFaceup() and c:IsSetCard(SET_THE_WINGED_DRAGON_OF_RA)
end

function s.damcon(e,tp,eg,ep,ev,re,r,rp)
	return Duel.IsExistingMatchingCard(s.rafilter,tp,LOCATION_MZONE,0,1,nil)
		and Duel.GetFlagEffect(tp,id)==0
end

function s.damtg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return true end
	Duel.SetOperationInfo(0,CATEGORY_RECOVER,nil,0,tp,1000)
end

function s.damop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	if Duel.Recover(tp,1000,REASON_EFFECT)>0 and Duel.GetFlagEffect(tp,id)==0 then
		Duel.RegisterFlagEffect(tp,id,0,0,1)
		--No effect damage while you control a "The Winged Dragon of Ra" monster
		local e1=Effect.CreateEffect(c)
		e1:SetDescription(aux.Stringid(id,1))
		e1:SetType(EFFECT_TYPE_FIELD)
		e1:SetProperty(EFFECT_FLAG_PLAYER_TARGET+EFFECT_FLAG_CLIENT_HINT)
		e1:SetCode(EFFECT_NO_EFFECT_DAMAGE)
		e1:SetTargetRange(1,0)
		e1:SetCondition(s.effectcon)
		Duel.RegisterEffect(e1,tp)

		local e2=e1:Clone()
		e2:SetCode(EFFECT_CHANGE_DAMAGE)
		e2:SetValue(s.damval)
		Duel.RegisterEffect(e2,tp)
	end
end

function s.effectcon(e)
	return Duel.IsExistingMatchingCard(s.rafilter,e:GetHandlerPlayer(),LOCATION_MZONE,0,1,nil)
end

function s.damval(e,re,val,r,rp,rc)
	if (r&REASON_EFFECT)~=0 then return 0 end
	return val
end
AddCSLuaFile( "shared.lua" )
AddCSLuaFile( "cl_init.lua" )
include("shared.lua")

function ENT:OnSpawn( PObj )
	local DriverSeat = self:AddDriverSeat( Vector(0,0,10), Angle(0,-90,0) )
	DriverSeat.HidePlayer = true

	local ID = self:LookupAttachment( "muzzle" )
	local Muzzle = self:GetAttachment( ID )
	self.SNDTurret = self:AddSoundEmitter( self:WorldToLocal( Muzzle.Pos ), "sw/vehicles/weapons/m61_loop.wav", "sw/vehicles/weapons/m61_loop_interior.wav" )
	self.SNDTurret:SetSoundLevel( 95 )
	self.SNDTurret:SetParent( self, ID )

	self.SNDTurretStop = self:AddSoundEmitter( self:WorldToLocal( Muzzle.Pos ), "sw/vehicles/weapons/m61_lastshot.wav", "sw/vehicles/weapons/m61_lastshot_interior.wav" )
	self.SNDTurretStop:SetSoundLevel( 95 )
	self.SNDTurretStop:SetParent( self, ID )
end
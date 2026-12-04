import {onCall, HttpsError} from 'firebase-functions/v2/https';
import {onSchedule} from 'firebase-functions/v2/scheduler';
import {setGlobalOptions} from 'firebase-functions/v2';
import * as admin from 'firebase-admin';

admin.initializeApp();
setGlobalOptions({region: 'europe-west1', maxInstances: 10});
const db = admin.firestore();
const VIP_THRESHOLDS: Record<number, number> = {1:50000,2:125000,3:250000,4:500000,5:1000000,6:2500000,7:5000000};
function uidOf(req: any): string { if (!req.auth) throw new HttpsError('unauthenticated','سجل الدخول أولاً'); return req.auth.uid; }
function requireAdmin(req: any): string { const uid=uidOf(req); if (req.auth?.token?.superAdmin !== true) throw new HttpsError('permission-denied','هذه العملية للمالك فقط'); return uid; }
function vipFor(spent: number): number { let level=0; for (const [k,v] of Object.entries(VIP_THRESHOLDS)) if (spent>=v) level=Math.max(level,Number(k)); return level; }

// Gifts are processed atomically. Client apps cannot directly change wallet balances.
export const sendGift = onCall(async (req) => {
 const fromUid=uidOf(req); const {roomId,toUid,amount}=req.data ?? {};
 if (typeof roomId!=='string'||typeof toUid!=='string'||!Number.isSafeInteger(amount)||amount<=0||amount>10000000) throw new HttpsError('invalid-argument','بيانات الهدية غير صحيحة');
 if (fromUid===toUid) throw new HttpsError('failed-precondition','لا يمكن إرسال هدية لنفسك');
 const fromRef=db.doc(`users/${fromUid}`), toRef=db.doc(`users/${toUid}`), roomRef=db.doc(`rooms/${roomId}`);
 return db.runTransaction(async tx=>{
  const [fromSnap,toSnap,roomSnap]=await Promise.all([tx.get(fromRef),tx.get(toRef),tx.get(roomRef)]);
  if(!fromSnap.exists||!toSnap.exists||!roomSnap.exists) throw new HttpsError('not-found','الحساب أو الغرفة غير موجودة');
  const from=fromSnap.data()!, to=toSnap.data()!, room=roomSnap.data()!;
  if(from.isBanned===true||to.isBanned===true) throw new HttpsError('permission-denied','الحساب موقوف');
  if(room.isPrivate===true && !(room.memberIds??[]).includes(fromUid)) throw new HttpsError('permission-denied','الغرفة خاصة');
  const walletRef=db.doc(`wallets/${fromUid}`), recipientWalletRef=db.doc(`wallets/${toUid}`);
  const [walletSnap,recipientWalletSnap]=await Promise.all([tx.get(walletRef),tx.get(recipientWalletRef)]);
  const balance=Number(walletSnap.data()?.coins??0);
  if(balance<amount) throw new HttpsError('failed-precondition','رصيدك لا يكفي');
  const spent=Number(from.supportSpentCoins??0)+amount;
  const oldRoomSupport=Number(room.supportCoins??0), newRoomSupport=oldRoomSupport+amount;
  const configSnap=await tx.get(db.doc('levelConfig/default'));
  const pointsPerCoin=Number(configSnap.data()?.ownerLevelPointsPerCoin??1);
  const oldPoints=Number(from.levelPoints??0), newPoints=oldPoints+Math.floor(amount*pointsPerCoin);
  const thresholds=(configSnap.data()?.thresholds??[0,1000,5000,15000,30000,60000,100000,200000]) as number[];
  let level=0; for(let i=0;i<thresholds.length;i++) if(newPoints>=Number(thresholds[i])) level=i;
  const vip=vipFor(spent);
  tx.set(walletRef,{coins:balance-amount,updatedAt:admin.firestore.FieldValue.serverTimestamp()},{merge:true});
  tx.set(recipientWalletRef,{coins:Number(recipientWalletSnap.data()?.coins??0)+Math.floor(amount*.4),updatedAt:admin.firestore.FieldValue.serverTimestamp()},{merge:true});
  tx.update(fromRef,{supportSpentCoins:spent,levelPoints:newPoints,level,vipLevel:vip});
  tx.update(roomRef,{supportCoins:newRoomSupport,updatedAt:admin.firestore.FieldValue.serverTimestamp()});
  const ledgerRef=db.collection('giftLedger').doc();
  tx.create(ledgerRef,{fromUid,toUid,roomId,amount,recipientShare:Math.floor(amount*.4),createdAt:admin.firestore.FieldValue.serverTimestamp()});
  return {ok:true,level,vipLevel:vip,spentCoins:spent};
 });
});

export const setUserVip = onCall(async req=>{
 const adminUid=requireAdmin(req); const {targetUid,vipLevel}=req.data??{};
 if(typeof targetUid!=='string'||!Number.isInteger(vipLevel)||vipLevel<0||vipLevel>7) throw new HttpsError('invalid-argument','المستوى غير صحيح');
 const ref=db.doc(`users/${targetUid}`);
 await db.runTransaction(async tx=>{const snap=await tx.get(ref);if(!snap.exists)throw new HttpsError('not-found','المستخدم غير موجود');if(snap.data()?.isOwner===true)throw new HttpsError('failed-precondition','لا تعدّل حساب المالك من هذه العملية');tx.update(ref,{vipLevel});tx.create(db.collection('adminLogs').doc(),{adminUid,action:'setVip',targetUid,vipLevel,createdAt:admin.firestore.FieldValue.serverTimestamp()});});
 return {ok:true};
});
export const setUserBan = onCall(async req=>{
 const adminUid=requireAdmin(req); const {targetUid,banned}=req.data??{};
 if(typeof targetUid!=='string'||typeof banned!=='boolean')throw new HttpsError('invalid-argument','بيانات الحظر غير صحيحة');
 const ref=db.doc(`users/${targetUid}`); await db.runTransaction(async tx=>{const snap=await tx.get(ref);if(!snap.exists)throw new HttpsError('not-found','المستخدم غير موجود');if(snap.data()?.isOwner===true)throw new HttpsError('failed-precondition','لا يمكن حظر المالك');tx.update(ref,{isBanned:banned});tx.create(db.collection('adminLogs').doc(),{adminUid,action:banned?'ban':'unban',targetUid,createdAt:admin.firestore.FieldValue.serverTimestamp()});});return {ok:true};
});
export const updateLevelConfig = onCall(async req=>{
 const adminUid=requireAdmin(req); const {thresholds,ownerLevelPointsPerCoin}=req.data??{};
 if(!Array.isArray(thresholds)||thresholds.length<2||thresholds.length>30||thresholds.some((n:any)=>!Number.isSafeInteger(n)||n<0)||thresholds.some((n:number,i:number)=>i>0&&n<=thresholds[i-1])||typeof ownerLevelPointsPerCoin!=='number'||ownerLevelPointsPerCoin<=0||ownerLevelPointsPerCoin>1000) throw new HttpsError('invalid-argument','إعدادات الليفل غير صحيحة');
 await db.doc('levelConfig/default').set({thresholds,ownerLevelPointsPerCoin,updatedAt:admin.firestore.FieldValue.serverTimestamp(),updatedBy:adminUid},{merge:true});return {ok:true};
});

// Hourly 100-coin reward; capped at 24 hours of offline accrual until owner selects a different cap.
export const hourlyRewards = onSchedule('every 60 minutes', async()=>{
 const cfg=(await db.doc('levelConfig/rewards').get()).data()??{};
 const rewardCoins=Number(cfg.coinsPerHour??100), capHours=Number(cfg.maxAccrualHours??24);
 const now=admin.firestore.Timestamp.now(); const users=await db.collection('users').where('isBanned','==',false).get();
 for(const userDoc of users.docs){
  await db.runTransaction(async tx=>{
   const ref=userDoc.ref, snap=await tx.get(ref); if(!snap.exists)return;
   const data=snap.data()!; const last=data.lastRewardAt as admin.firestore.Timestamp|undefined;
   const elapsed=last?Math.floor((now.toMillis()-last.toMillis())/3600000):1;
   const hours=Math.max(0,Math.min(capHours,elapsed)); if(hours<1)return;
   const walletRef=db.doc(`wallets/${userDoc.id}`), wallet=await tx.get(walletRef);
   tx.set(walletRef,{coins:Number(wallet.data()?.coins??0)+hours*rewardCoins,updatedAt:now},{merge:true});
   tx.update(ref,{lastRewardAt:now});
   tx.create(db.collection('rewardLedger').doc(),{uid:userDoc.id,hours,coins:hours*rewardCoins,createdAt:now});
  });
 }
});
  

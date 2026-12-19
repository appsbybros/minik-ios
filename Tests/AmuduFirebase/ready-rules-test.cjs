// The Ready step (app ReadyGate) only uses writes the current rules already allow: no rules change to deploy.
// Each write below is the one the Android app makes, in the same shape. Emulator only.
const fs=require('fs');
const {initializeTestEnvironment,assertSucceeds,assertFails}=require('@firebase/rules-unit-testing');
const {ref,set,get,update,serverTimestamp}=require('firebase/database');
(async()=>{
 const env=await initializeTestEnvironment({projectId:'demo-minik-amudu',database:{host:'127.0.0.1',port:Number(process.env.AMUDU_DATABASE_PORT||9006),rules:fs.readFileSync(__dirname+'/database.rules.json','utf8')}});
 const db=id=>env.authenticatedContext(id).database(),host=db('host'),alice=db('alice'),bob=db('bob'),outsider=db('outsider');
 const room='minikAmudu/rooms/READY2';let passed=0;
 const yes=async p=>{await assertSucceeds(p);passed++},no=async p=>{await assertFails(p);passed++};
 const cfg={scene:'PARK',ball:'FOAM',freeze:'FREEZE',participants:4,turns:0,daylight:'NOON',throwMode:'STANDARD',wind:'NONE',huddleSeconds:24,controlsRevision:2};
 // Codec.member + the Ready step's fields (readyStep, joinedAt); a guest is "ready" at once for older hosts.
 const member=(id,slot,ready)=>({id,slot,name:id,character:'miniko',bot:false,hebrew:false,ready,connected:true,motionProtocol:2,gameProtocol:2,readyStep:1,joinedAt:serverTimestamp()});
 await env.withSecurityRulesDisabled(async ctx=>{await set(ref(ctx.database(),room),null)});
 await yes(set(ref(host,room),{meta:{host:'host',phase:'lobby',leaseUntil:Date.now()+8000,epoch:1,seed:1,config:cfg},members:{host:member('host','0',false)},slots:{0:'host'}}));
 for(const [who,id,slot] of [[alice,'alice','1'],[bob,'bob','2']]){
  await yes(set(ref(who,room+'/slots/'+slot),id));await yes(set(ref(who,room+'/members/'+id),member(id,slot,true)));
  // registerPresence
  await yes(update(ref(who,room+'/members/'+id),{connected:true,motionProtocol:2,gameProtocol:2,readyStep:1}));
 }
 // Start: the host's meta transaction opens the game and the Ready step together.
 const now=Date.now();const gate={startedAt:now,promptAt:now+60000,done:false,firstHost:'host'};
 const meta={host:'host',phase:'playing',leaseUntil:now+8000,epoch:1,seed:1,config:cfg,readyGate:gate};
 await yes(set(ref(host,room+'/meta'),meta));
 await yes(get(ref(alice,room+'/meta/readyGate')));
 // Each player taps Ready on their own node only.
 await yes(set(ref(alice,room+'/members/alice/playReady'),true));
 await no(set(ref(alice,room+'/members/bob/playReady'),true));
 await no(set(ref(outsider,room+'/members/alice/playReady'),false));
 // Only the host changes the Ready step.
 await no(set(ref(alice,room+'/meta/readyGate/done'),true));
 await no(set(ref(alice,room+'/meta/readyGate/excluded/bob'),true));
 await yes(set(ref(host,room+'/meta/readyGate/promptAt'),now+120000));
 // The host did not answer: it hands the host role to Alice (meta transaction), after its last snapshot.
 await yes(set(ref(host,room+'/public'),{time:0,phase:'CIRCLE',actors:{host:{penalties:0}},ball:{height:1}}));
 await yes(set(ref(host,room+'/checkpoint'),{time:0}));
 await yes(set(ref(host,room+'/meta'),{...meta,host:'alice',epoch:2,leaseUntil:Date.now()+8000,readyGate:{...gate,promptAt:Date.now()}}));
 await no(set(ref(host,room+'/public/time'),1));
 await no(set(ref(host,room+'/meta/readyGate/done'),true));
 await yes(get(ref(alice,room+'/checkpoint')));
 await yes(set(ref(alice,room+'/public'),{time:0,phase:'CIRCLE',actors:{host:{penalties:0}},ball:{height:1}}));
 await yes(set(ref(alice,room+'/meta/leaseUntil'),Date.now()+8000));
 // Alice starts without Bob: the Ready step closes, Bob is left out, and Bob's app leaves the game.
 await yes(update(ref(alice,room),{'meta/readyGate/done':true,'meta/readyGate/excluded/bob':true}));
 await yes(update(ref(bob,room+'/members/bob'),{connected:false,left:true}));
 // A host that vanished: its lease runs out and a player claims the host role (claim() also moves promptAt).
 const claimRoom='minikAmudu/rooms/READY3';
 await yes(set(ref(host,claimRoom),{meta:{host:'host',phase:'lobby',leaseUntil:Date.now()+8000,epoch:1,seed:2,config:cfg},members:{host:member('host','0',false)},slots:{0:'host'}}));
 await yes(set(ref(alice,claimRoom+'/slots/1'),'alice'));await yes(set(ref(alice,claimRoom+'/members/alice'),member('alice','1',true)));
 const claimGate={startedAt:Date.now()-200000,promptAt:Date.now()-140000,done:false,firstHost:'host'};
 const claimMeta={host:'host',phase:'playing',leaseUntil:Date.now()+8000,epoch:1,seed:2,config:cfg,readyGate:claimGate};
 await yes(set(ref(host,claimRoom+'/meta'),claimMeta));
 await no(set(ref(alice,claimRoom+'/meta'),{...claimMeta,host:'alice',epoch:2,leaseUntil:Date.now()+8000}));
 await yes(set(ref(host,claimRoom+'/meta/leaseUntil'),0));
 await yes(set(ref(alice,claimRoom+'/meta'),{...claimMeta,leaseUntil:Date.now()+8000,host:'alice',epoch:2,readyGate:{...claimGate,promptAt:Date.now()}}));
 await env.withSecurityRulesDisabled(async ctx=>{await set(ref(ctx.database(),room),null);await set(ref(ctx.database(),claimRoom),null)});
 console.log(JSON.stringify({readyStep:{passed,failed:0,productionWrites:0}},null,2));await env.cleanup();
})().catch(e=>{console.error(e);process.exit(1)});

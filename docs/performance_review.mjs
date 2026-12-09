// COLAPSO: offline benchmark review. No automatic production activation.
// Run: node docs/performance_review.mjs build/renderer_isolation_gl_compatibility.json build/renderer_isolation_mobile.json
// Kept under docs to avoid replacing a pending Android CI run.
import {readFileSync} from "node:fs";
function review(report) {
  if(!Array.isArray(report.rows))throw Error("Missing rows");
  const by=new Map();
  for(const r of report.rows){if(by.has(r.scenario))throw Error("Duplicate scenario "+r.scenario);by.set(r.scenario,r)}
  const metric=(r,k)=>{const v=r?.frames?.[k];return Number.isFinite(v)&&v>0?v:null};
  const b=metric(by.get("baseline_before"),"mean_ms"),a=metric(by.get("baseline_after"),"mean_ms"),bp=metric(by.get("baseline_before"),"p95_ms"),ap=metric(by.get("baseline_after"),"p95_ms");
  if([b,a,bp,ap].some(v=>v===null))throw Error("Incomplete baseline");
  const base=(a+b)/2,p95=(bp+ap)/2,drift=Math.abs(a-b)/base*100,threshold=Math.max(3,drift);
  const result={renderer:report.renderer??"unknown",baseline_ms:base,baseline_p95_ms:p95,drift_pct:drift,threshold_pct:threshold,cases:[]};
  for(const [name,r] of by){
    if(name.startsWith("baseline_"))continue;
    const ms=metric(r,"mean_ms"),tail=metric(r,"p95_ms");
    if(ms===null||tail===null){result.cases.push({scenario:name,status:"INVALID_MEASUREMENT"});continue}
    const reverse=name==="without_ground_culling";
    const gain=reverse?(ms-base)/ms*100:(base-ms)/base*100;
    const p95Change=reverse?(tail-p95)/tail*100:(p95-tail)/p95*100;
    const experimental=["compact_light_footprints","partitioned_ground_lab","opaque_ground_overdraw_lab"].includes(name);
    let active=true;
    if(name==="compact_light_footprints")active=Number(r.compact_lights)>0&&Number(r.light_source_pixels)>Number(r.light_compact_pixels);
    if(name==="partitioned_ground_lab")active=r.ground_partition_lab===true;
    if(name==="opaque_ground_overdraw_lab")active=r.ground_overdraw_active===true&&Number(r.ground_overdraw_saved_world_area)>0;
    const visual=r.visual_diff_sample;
    const validVisual=visual?.available===true&&Number.isFinite(visual.samples)&&visual.samples>0&&Number.isFinite(visual.changed_over_one_byte)&&visual.changed_over_one_byte>=0&&visual.changed_over_one_byte<=visual.samples&&Number.isFinite(visual.mean_max_channel_delta)&&Number.isFinite(visual.max_channel_delta);
    const visualChanges=validVisual?visual.changed_over_one_byte/visual.samples*100:null;
    let status;
    if(!experimental&&!reverse)status="DIAGNOSTIC_ONLY";
    else if(!active)status="NOT_ACTIVATED";
    else if(drift>5)status="UNSTABLE_BASELINE";
    else if(gain < -threshold||p95Change < -threshold)status="REGRESSION";
    else if(gain < threshold)status="INCONCLUSIVE_GAIN";
    else if(experimental&&(!validVisual||visualChanges>0))status="VISUAL_REVIEW_REQUIRED";
    else status="CANDIDATE_FOR_DEVICE_VALIDATION";
    result.cases.push({scenario:name,mean_ms:ms,p95_ms:tail,gain_pct:gain,p95_gain_pct:p95Change,draw_calls:r.draw_calls_mean??null,ground_commands:r.ground_commands_submitted??null,visual_changed_pct:visualChanges,status});
  }
  return result;
}
function selfTest(){
 const synth=(scenario,extra={},ms=8,tail=9,after=10)=>review({renderer:"fixture",rows:[{scenario:"baseline_before",frames:{mean_ms:10,p95_ms:11}},{scenario,frames:{mean_ms:ms,p95_ms:tail},...extra},{scenario:"baseline_after",frames:{mean_ms:after,p95_ms:11}}]}).cases[0].status;
 const zero={available:true,samples:100,changed_over_one_byte:0,mean_max_channel_delta:0,max_channel_delta:0};
 const cases=[
 [synth("compact_light_footprints",{compact_lights:0}),"NOT_ACTIVATED"],
 [synth("opaque_ground_overdraw_lab",{ground_overdraw_active:true,ground_overdraw_saved_world_area:200}),"VISUAL_REVIEW_REQUIRED"],
 [synth("partitioned_ground_lab",{ground_partition_lab:true,visual_diff_sample:{...zero,changed_over_one_byte:1,max_channel_delta:0.1}}),"VISUAL_REVIEW_REQUIRED"],
 [synth("partitioned_ground_lab",{ground_partition_lab:true,visual_diff_sample:zero}),"CANDIDATE_FOR_DEVICE_VALIDATION"],
 [synth("without_ground_culling",{},10.1,11.1),"INCONCLUSIVE_GAIN"],
 [synth("without_ground_culling",{},10.1,9),"REGRESSION"],
 [synth("partitioned_ground_lab",{ground_partition_lab:true},12,13),"REGRESSION"],
 [synth("partitioned_ground_lab",{ground_partition_lab:true},8,9,11),"UNSTABLE_BASELINE"],
 [synth("without_ground_layer"),"DIAGNOSTIC_ONLY"]
 ];if(cases.some(([a,b])=>a!==b))throw Error(JSON.stringify(cases));return cases.length;
}
const paths=process.argv.slice(2);
if(paths.length===1&&paths[0]==="--self-test"){console.log("PASS "+selfTest()+" benchmark review tests");process.exit(0)}
if(!paths.length){console.error("Provide renderer_isolation_*.json files.");process.exit(2)}
for(const path of paths){
  try { console.log(JSON.stringify(review(JSON.parse(readFileSync(path,"utf8"))),null,2)); }
  catch(e){ console.error(path+": "+e.message);process.exitCode=1; }
}

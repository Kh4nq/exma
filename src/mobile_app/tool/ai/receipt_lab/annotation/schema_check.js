// Offline validator for the JSON Schema keywords used in schema.json (not a general-purpose implementation).
(function(root){'use strict';
 function check(value,schema){const errors=[];
  function visit(v,s,path,out){
   if(s.$ref){const target=s.$ref.slice(2).split('/').reduce((o,k)=>o[k],schema);visit(v,target,path,out);}
   for(const sub of s.allOf||[])visit(v,sub,path,out);
   if(s.if){const test=[];visit(v,s.if,path,test);if(!test.length&&s.then)visit(v,s.then,path,out);else if(test.length&&s.else)visit(v,s.else,path,out);}
   if('const'in s&&JSON.stringify(v)!==JSON.stringify(s.const))out.push(path+': const');
   if(s.enum&&!s.enum.some(x=>JSON.stringify(x)===JSON.stringify(v)))out.push(path+': enum');
   const type=Array.isArray(v)?'array':v===null?'null':typeof v==='number'&&Number.isInteger(v)?'integer':typeof v;
   if(s.type){const types=Array.isArray(s.type)?s.type:[s.type];if(!types.includes(type)&&!(type==='integer'&&types.includes('number'))){out.push(path+': type');return;}}
   if(typeof v==='string'){if(s.pattern&&!new RegExp(s.pattern).test(v))out.push(path+': pattern');if(s.minLength&&v.length<s.minLength)out.push(path+': minLength');}
   if(typeof v==='number'&&s.minimum!==undefined&&v<s.minimum)out.push(path+': minimum');
   if(Array.isArray(v)){if(s.minItems!==undefined&&v.length<s.minItems||s.maxItems!==undefined&&v.length>s.maxItems)out.push(path+': array length');if(s.items)v.forEach((x,i)=>visit(x,s.items,path+'/'+i,out));}
   else if(v&&typeof v==='object'){
    for(const k of s.required||[])if(!(k in v))out.push(path+'/'+k+': required');
    for(const [k,x]of Object.entries(v)){if(s.properties?.[k])visit(x,s.properties[k],path+'/'+k,out);else if(s.additionalProperties===false)out.push(path+'/'+k+': additional property');}
   }
  }visit(value,schema,'$',errors);return errors;
 }
 if(typeof module!=='undefined'&&module.exports)module.exports=check;else root.AnnotationSchemaCheck=check;
})(globalThis);

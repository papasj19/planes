import DateTimePicker from '@react-native-community/datetimepicker';
import React,{useState} from 'react';
import {Platform,View} from 'react-native';
import {Btn,T,niceDate,toDate,today} from './ui';
export function DateField({value,onChange}:{value:string;onChange:(v:string)=>void}){
  const [open,setOpen]=useState(false),pick=(_:any,d?:Date)=>{setOpen(false);if(d)onChange(today(d))};
  return <View style={{gap:5}}><T small bold>Date</T>
    {Platform.OS==='ios'?<View style={{alignItems:'flex-start'}}><DateTimePicker value={toDate(value)} mode="date" display="compact" maximumDate={new Date()} onChange={pick}/></View>
    :<><Btn title={niceDate(value)} onPress={()=>setOpen(true)}/>{open?<DateTimePicker value={toDate(value)} mode="date" maximumDate={new Date()} onChange={pick}/>:null}</>}
  </View>;
}

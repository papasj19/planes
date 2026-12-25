import React from 'react';
import {Field} from './ui';
export const DateField=({value,onChange}:{value:string;onChange:(v:string)=>void})=><Field label="Date" value={value} onChangeText={onChange}/>;

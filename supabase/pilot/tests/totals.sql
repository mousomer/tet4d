do $$
declare u uuid:=gen_random_uuid(); s uuid:=gen_random_uuid(); f uuid:=gen_random_uuid(); r text;
begin
 alter table auth.users disable trigger school_enrol;
 insert into auth.users values(u);
 alter table auth.users enable trigger school_enrol;
 insert into auth.sessions values(s,u);
 insert into school.people(id,origin,recovery,email) values(u,'school','school','owner@school.test');
 perform set_config('test.uid',u::text,true);
 perform set_config('test.sid',s::text,true);
 perform public.school_command('session',jsonb_build_object('actor',u,'sid',s,'kind','email'));
 set local role authenticated;
 r:=public.history_sync('totals',f,null,null,current_date,1,1,100);
 assert (select count(*) from public.short_totals)=1;
 reset role;
 delete from school.sessions;
 set local role authenticated;
 assert (select count(*) from public.short_totals)=0;
 reset role;
end $$;

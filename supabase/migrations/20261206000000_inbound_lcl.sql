-- LCL·항공 보세운송현황을 세 번째 입고로(port 'LCL', kind '입고-LCL').
-- 컨테이너 대신 화물차로도 들어오므로 구분(항공·LCL·역보세·TOT·내국)과 차량을 따로 둔다. replace_days는 새 열을 그대로 받는다.
alter table public.inbound drop constraint inbound_port_check;
alter table public.inbound add constraint inbound_port_check check (port in ('북항', '신항', 'LCL'));
alter table public.inbound add column cargo text, add column vehicles text;

alter table public.upload_log drop constraint upload_log_kind_check;
alter table public.upload_log add constraint upload_log_kind_check check (kind in ('입고-북항', '입고-신항', '입고-LCL', '출고'));

-- 3. 하루치 통째 교체 (관리자 전용, 한 트랜잭션) — 입고 종류에 LCL 추가 외에는 그대로
create or replace function public.replace_days(kind text, base_dates date[], rows jsonb, file_name text)
returns bigint
language plpgsql security definer set search_path = public as $$
#variable_conflict use_variable
declare
  new_id bigint;
  n int;
begin
  if public.app_role() <> 'admin' then
    raise exception '관리자만 업로드할 수 있어요' using errcode = '42501';
  end if;

  if kind = '출고' then
    delete from public.outbound where base_date = any (base_dates);
    insert into public.outbound select * from jsonb_populate_recordset(null::public.outbound, rows);
  elsif kind in ('입고-북항', '입고-신항', '입고-LCL') then
    delete from public.inbound
      where port = (case kind when '입고-북항' then '북항' when '입고-신항' then '신항' else 'LCL' end)
        and base_date = any (base_dates);
    insert into public.inbound select * from jsonb_populate_recordset(null::public.inbound, rows);
  else
    raise exception '알 수 없는 종류: %', kind;
  end if;
  get diagnostics n = row_count;

  insert into public.upload_log (kind, base_dates, file_name, row_count)
    values (kind, base_dates, file_name, n)
    returning id into new_id;
  return new_id;
end
$$;
revoke execute on function public.replace_days(text, date[], jsonb, text) from public, anon;
grant execute on function public.replace_days(text, date[], jsonb, text) to authenticated;

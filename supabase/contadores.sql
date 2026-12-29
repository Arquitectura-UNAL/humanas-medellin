-- Contadores de Humanas Medellín: conectados ahora y horarios armados.
-- Viven en el proyecto de Supabase de la web de Sistemas, en un esquema propio que la API no expone:
-- desde la web solo se puede llamar a public.humanas_pulso, que devuelve dos números.
-- No guarda nombres, correos, IP ni materias: solo un código al azar por dispositivo y la carrera.
create schema if not exists humanas;
revoke all on schema humanas from public, anon, authenticated;

-- Quién dio señal hace poco. Sin registro de cambios en disco (unlogged) y sin índice en la hora: cada señal es una escritura mínima.
create unlogged table if not exists humanas.presencia (
  id uuid primary key,
  visto timestamptz not null default now()
) with (fillfactor = 50);
drop index if exists humanas.presencia_visto;

create table if not exists humanas.horarios (
  id uuid not null,
  carrera text not null check (carrera in ('politica','economia','historia')),
  desde timestamptz not null default now(),
  primary key (id, carrera)
);
-- Los dos números ya sumados. Se vuelven a contar máximo una vez por minuto, entren diez personas o diez mil.
create table if not exists humanas.totales (
  unica boolean primary key default true check (unica),
  conectados int not null default 0,
  armados int not null default 0,
  contado timestamptz not null default '-infinity'
) with (fillfactor = 50);
insert into humanas.totales default values on conflict do nothing;
alter table humanas.presencia enable row level security;
alter table humanas.horarios enable row level security;
alter table humanas.totales enable row level security;

-- Conectado: dio señal en los últimos 6 minutos (la web la da cada 5). Un horario cuenta una vez por dispositivo y carrera.
-- Los topes evitan que alguien llene la base a punta de códigos inventados.
create or replace function public.humanas_pulso(aparato uuid default null, carreras text[] default '{}')
returns json language plpgsql volatile security definer set search_path = '' as $$
declare t humanas.totales; nuevos int;
begin
  select * into t from humanas.totales;
  if aparato is not null and t.conectados < 5000 then
    insert into humanas.presencia (id) values (aparato) on conflict (id) do update set visto = now()
      where presencia.visto < now() - interval '1 minute';
  end if;
  if aparato is not null and cardinality(carreras) between 1 and 3 and t.armados < 50000 then
    insert into humanas.horarios (id, carrera)
      select distinct aparato, c from unnest(carreras) c
      where c in ('politica','economia','historia')
      on conflict do nothing;
    get diagnostics nuevos = row_count;
    if nuevos > 0 then update humanas.totales set armados = armados + nuevos where unica returning * into t; end if;
  end if;
  -- «where unica»: la API de Supabase rechaza un update sin where. Solo cuenta quien llega primero después de un minuto; los demás no esperan y leen lo que haya
  if t.contado < now() - interval '1 minute' then
    perform from humanas.totales where contado < now() - interval '1 minute' for update skip locked;
    if found then
      delete from humanas.presencia where visto < now() - interval '6 minutes';
      update humanas.totales set contado = now(),
        conectados = (select count(*) from humanas.presencia),
        armados = (select count(*) from humanas.horarios)
      where unica returning * into t;
    end if;
  end if;
  return json_build_object('conectados', t.conectados, 'armados', t.armados);
end $$;
revoke all on function public.humanas_pulso(uuid, text[]) from public;
grant execute on function public.humanas_pulso(uuid, text[]) to anon, authenticated;

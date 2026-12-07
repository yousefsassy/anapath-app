-- Proves that row-level security isolates laboratories. Run as an ordinary (non-superuser) role.
-- Everything happens in one transaction that is rolled back, so no data remains.
BEGIN;

INSERT INTO laboratories (id, name) VALUES (900001, 'RLS check A'), (900002, 'RLS check B');

SELECT set_config('app.current_laboratory_id', '900001', true);
INSERT INTO patients (laboratory_id, first_name, last_name, age, sex)
VALUES (900001, 'Check', 'Patient', 40, 'F');

DO $$
BEGIN
  IF (SELECT count(*) FROM patients WHERE laboratory_id = 900001) <> 1 THEN
    RAISE EXCEPTION 'a laboratory cannot read its own patient';
  END IF;

  PERFORM set_config('app.current_laboratory_id', '900002', true);

  IF (SELECT count(*) FROM patients WHERE laboratory_id = 900001) <> 0 THEN
    RAISE EXCEPTION 'another laboratory can read the patient';
  END IF;

  BEGIN
    INSERT INTO patients (laboratory_id, first_name, last_name, age, sex)
    VALUES (900001, 'Intruder', 'Row', 40, 'M');
    RAISE EXCEPTION 'another laboratory can write into this laboratory';
  EXCEPTION
    WHEN insufficient_privilege THEN NULL;  -- expected: rejected by the policy
  END;
END $$;

ROLLBACK;

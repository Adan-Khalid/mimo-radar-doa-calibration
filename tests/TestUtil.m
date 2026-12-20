classdef TestUtil < matlab.unittest.TestCase
    % The hashes that let run_all resume, against the published SHA-256 test vectors.

    methods (Test)

        function text_hash_matches_the_standard_vectors(tc)
            tc.verifyEqual(mimo.util.sha256_text('abc'), ...
                'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad');
            tc.verifyEqual(mimo.util.sha256_text(''), ...
                'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855');
            % One byte goes to Java as a scalar, not an array.
            tc.verifyEqual(mimo.util.sha256_bytes(uint8('a')), ...
                'ca978112ca1bbdcafac231b39a23dc4da786eff8147c4e72b9807785afee48bb');
        end

        function file_hash_equals_the_system_tool(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            file = fullfile(folder, 'abc.txt');
            fid = fopen(file, 'w');
            fwrite(fid, uint8('abc'), 'uint8');
            fclose(fid);
            expected = 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad';
            tc.verifyEqual(mimo.util.sha256_file(file), expected);
            try
                fromSystem = mimo.util.sha256_system(file);
            catch err
                tc.assumeFail(['no system SHA-256 tool here: ', err.message]);
            end
            tc.verifyEqual(fromSystem, expected);
        end

    end

end

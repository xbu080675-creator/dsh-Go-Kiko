import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:dsh_app/plugins/github/plugin_github_api.dart';

void main() {
  test('allow only public HTTPS github repository links', () {
    expect(PluginGitHubRepo.parse('git+https://github.com/Owner/Repo.git')?.fullName, 'Owner/Repo');
    expect(PluginGitHubRepo.parse('https://github.com/Owner/Repo/issues/1')?.fullName, 'Owner/Repo');
    for (final invalid in ['https://github.com.evil.test/a/b', 'https://user@github.com/a/b',
      'http://github.com/a/b', 'https://github.com:8443/a/b', 'file:///a/b', 'npm:foo']) {
      expect(PluginGitHubRepo.parse(invalid), isNull);
    }
  });
  test('issues exclude PRs, preserve source and never send authorization', () async {
    final api = PluginGitHubApi(const PluginGitHubRepo('Owner','Repo'), client: MockClient((request) async {
      expect(request.url.host, 'api.github.com');
      expect(request.url.path, '/repos/Owner/Repo/issues');
      expect(request.headers.keys.map((x) => x.toLowerCase()), isNot(contains('authorization')));
      expect(request.url.queryParameters['state'], 'all');
      return http.Response(jsonEncode([
        {'number':1,'title':'Import failed','state':'open','body':'Example','comments':2,'user':{'login':'reporter'}},
        {'number':2,'title':'PR','pull_request':{}},
      ]), 200);
    }));
    addTearDown(api.close);
    final list = await api.issues();
    expect(list, hasLength(1));
    expect(list.single.matches('import FAILED'), isTrue);
    expect(list.single.matches('#1'), isTrue);
  });
  test('public API mirror only receives fixed repository path and query', () async {
    final requested = <Uri>[];
    final api = PluginGitHubApi(const PluginGitHubRepo('Owner','Repo'),
      mirrorResolver: () async => Uri.parse('https://mirror.example/api'),
      client: MockClient((request) async {
        requested.add(request.url);
        expect(request.headers.keys.map((x) => x.toLowerCase()), isNot(contains('authorization')));
        return request.url.host == 'api.github.com' ? http.Response('{}', 503) : http.Response('[]', 200);
      }));
    addTearDown(api.close);
    expect(await api.issues(), isEmpty);
    expect(requested.last.path, '/api/repos/Owner/Repo/issues');
    expect(requested.last.queryParameters['state'], 'all');
  });

  test('source browser pins commit and reads only bounded UTF8 file content', () async {
    final revision = 'a' * 40;
    final api = PluginGitHubApi(const PluginGitHubRepo('Owner','Repo'), client: MockClient((request) async {
      if (request.url.path.endsWith('/commits')) return http.Response(jsonEncode([{'sha':revision}]), 200);
      expect(request.url.queryParameters['ref'], revision);
      if (request.url.path.endsWith('/contents')) {
        return http.Response(jsonEncode([
          {'name':'client.js','path':'client.js','type':'file','size':3,'sha':'blob'},
          {'name':'escape','path':'../escape','type':'file','size':3,'sha':'blob'},
        ]), 200);
      }
      expect(request.url.path, '/repos/Owner/Repo/contents/client.js');
      return http.Response(jsonEncode({'type':'file','sha':'blob','encoding':'base64','content':'YWJj'}), 200);
    }));
    addTearDown(api.close);
    expect(await api.sourceRevision(), revision);
    final files = await api.sourceDirectory(revision, '');
    expect(files, hasLength(1));
    expect(await api.sourceText(revision, files.single), 'abc');
    await expectLater(api.sourceDirectory(revision, '../escape'), throwsArgumentError);
  });

  test('comments identify repository association; rate limit is explicit', () async {
    final api = PluginGitHubApi(const PluginGitHubRepo('Owner','Repo'), client: MockClient((request) async {
      if (request.url.path.endsWith('/comments')) {
        return http.Response('[{"body":"Fix","author_association":"OWNER","user":{"login":"owner"}}]', 200);
      }
      return http.Response('{}', 403, headers: {'x-ratelimit-remaining':'0'});
    }));
    addTearDown(api.close);
    expect((await api.comments(1)).single.maintainer, isTrue);
    await expectLater(api.issues(), throwsA(isA<PluginGitHubException>().having((e)=>e.kind,'kind','rate')));
  });
}

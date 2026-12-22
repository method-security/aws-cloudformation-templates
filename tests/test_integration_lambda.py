"""Runs the Lambda embedded in each CloudFormation template against fake AWS and Method APIs."""

import io
import json
import pathlib
import sys
import types
import unittest
import urllib.error
from unittest import mock

import yaml

TEMPLATES = pathlib.Path(__file__).parent.parent / "cloudformation"
ACCOUNT = "111111111111"


class Loader(yaml.SafeLoader):
    pass


Loader.add_multi_constructor("!", lambda loader, suffix, node: None)


class ClientError(Exception):
    def __init__(self, code):
        super().__init__(code)
        self.response = {"Error": {"Code": code}}


class Stack:
    """Enough of CloudFormation, IAM and Method to drive the handler."""

    def __init__(self, template):
        source = yaml.load((TEMPLATES / template).read_text(), Loader)
        code = source["Resources"]["MethodAPICallFunction"]["Properties"]["Code"]["ZipFile"]
        self.roles = {}
        self.providers = {}
        self.denials = 0
        self.trust = b'"arn:aws:iam::222222222222:role/workload"'
        self.responses = []
        boto3 = types.SimpleNamespace(client=lambda _: types.SimpleNamespace(get_role=self.get_role))
        modules = {
            "boto3": boto3,
            "botocore": types.ModuleType("botocore"),
            "botocore.exceptions": types.SimpleNamespace(ClientError=ClientError),
            "cfnresponse": types.SimpleNamespace(send=self.send),
        }
        self.module = {}
        with mock.patch.dict(sys.modules, modules):
            exec(compile(code, template, "exec"), self.module)

    def get_role(self, RoleName):
        if self.denials:
            self.denials -= 1
            raise ClientError("AccessDenied")
        if RoleName not in self.roles:
            raise ClientError("NoSuchEntity")
        condition = {"StringEquals": {"sts:ExternalId": self.roles[RoleName]}}
        return {"Role": {"AssumeRolePolicyDocument": {"Statement": [{"Condition": condition}]}}}

    def send(self, event, context, status, responseData=None, physicalResourceId=None, reason=None):
        self.responses.append((status, responseData, physicalResourceId))

    def urlopen(self, request, timeout):
        host, _, path = request.full_url.removeprefix("https://").partition("/")
        if path.endswith("/auth/getToken"):
            return io.BytesIO(b'{"access_token": "token"}')
        action = path.removeprefix("cloud-credentials/api/provider/")
        if (request.method, action) == ("GET", "trust-principal?partition=AWS"):
            if isinstance(self.trust, int):
                raise urllib.error.HTTPError(request.full_url, self.trust, "error", {}, io.BytesIO(b""))
            return io.BytesIO(self.trust)
        body = json.loads(request.data)
        key = (host, body.get("provider", body)["aws"]["arn"])
        route = (request.method, action)
        if route in (("PUT", "register"), ("PUT", "register-with-external-id")):
            if key in self.providers:
                raise urllib.error.HTTPError(request.full_url, 409, "conflict", {}, io.BytesIO(b"conflict"))
            external_id = body["externalId"] if action != "register" else "generated-id"
            self.providers[key] = {"id": f"provider-{key[1]}", "name": body["metadata"]["name"], "external": external_id}
            return io.BytesIO(json.dumps({
                "provider": {"id": self.providers[key]["id"]},
                "registration": {"aws": {"externalId": external_id}},
            }).encode())
        if route == ("POST", "metadata"):
            self.providers[key]["name"] = body["name"]
            return io.BytesIO(b"")
        if route == ("POST", "fetch"):
            return io.BytesIO(json.dumps(self.providers[key]).encode())
        if route == ("DELETE", "delete"):
            self.providers.pop(key, None)
            return io.BytesIO(b"")
        raise AssertionError(f"Unknown Method endpoint {route}")

    def invoke(self, request_type, properties, old=None, physical_id=None, resource="MethodAWSAccountIntegration"):
        event = {"RequestType": request_type, "ResourceProperties": properties, "ResourceType": f"Custom::{resource}"}
        if old is not None:
            event["OldResourceProperties"] = old
        if physical_id is not None:
            event["PhysicalResourceId"] = physical_id
        with mock.patch("urllib.request.urlopen", self.urlopen), mock.patch("time.sleep"):
            self.module["handler"](event, None)
        return self.responses[-1]


def properties(**overrides):
    return {
        "ClientId": "client", "ClientSecret": "secret", "MethodDomain": "example.test",
        "ProviderName": "Example", "IAMRoleName": "MethodIntegrationRole",
        "AccountId": ACCOUNT, "AWSPartition": "aws", **overrides,
    }


def key(role, domain="example.test"):
    return domain, f"arn:aws:iam::{ACCOUNT}:role/{role}"


class LambdaTest(unittest.TestCase):
    def before(self, template):
        stack = Stack(template)
        status, data, physical_id = stack.invoke("Create", properties())
        self.assertEqual(status, "SUCCESS")
        self.assertEqual(data["ExternalId"], "generated-id")
        stack.roles["MethodIntegrationRole"] = data["ExternalId"]
        return stack, physical_id

    def each_template(self):
        for template in ("method-integration.yaml", "method-stackset-template.yaml"):
            with self.subTest(template=template):
                yield self.before(template)

    def test_secret_and_name_change_keep_the_registration(self):
        for stack, _ in self.each_template():
            # Stacks created by 0.1.0 have a log stream name as their physical ID.
            status, data, physical_id = stack.invoke(
                "Update", properties(ClientSecret="rotated", ProviderName="Renamed"), properties(), "log-stream")
            self.assertEqual((status, physical_id), ("SUCCESS", "log-stream"))
            self.assertEqual(data["ExternalId"], "generated-id")
            self.assertEqual(data["ProviderId"], stack.providers[key("MethodIntegrationRole")]["id"])
            self.assertEqual(stack.providers[key("MethodIntegrationRole")]["name"], "Renamed")

    def test_role_rename_moves_the_registration(self):
        for stack, old_id in self.each_template():
            new = properties(IAMRoleName="MethodAssessmentRole")
            status, data, new_id = stack.invoke("Update", new, properties(), old_id)
            self.assertEqual((status, data["ExternalId"]), ("SUCCESS", "generated-id"))
            self.assertNotEqual(new_id, old_id)
            stack.invoke("Delete", properties(), physical_id=old_id)
            self.assertEqual(list(stack.providers), [key("MethodAssessmentRole")])
            self.assertEqual(stack.providers[key("MethodAssessmentRole")]["external"], "generated-id")

    def test_role_rename_rolls_back(self):
        for stack, old_id in self.each_template():
            new = properties(IAMRoleName="MethodAssessmentRole")
            _, _, new_id = stack.invoke("Update", new, properties(), old_id)
            status, data, restored_id = stack.invoke("Update", properties(), new, new_id)
            self.assertEqual((status, data["ExternalId"]), ("SUCCESS", "generated-id"))
            self.assertEqual(restored_id, old_id)
            stack.invoke("Delete", new, physical_id=new_id)
            self.assertEqual(list(stack.providers), [key("MethodIntegrationRole")])

    def test_rename_to_a_registered_arn_fails_without_moving(self):
        for stack, old_id in self.each_template():
            stack.providers[key("Taken")] = {"id": "other", "name": "other", "external": "other"}
            status, _, physical_id = stack.invoke("Update", properties(IAMRoleName="Taken"), properties(), old_id)
            self.assertEqual((status, physical_id), ("FAILED", old_id))

    def test_missing_external_id_fails_instead_of_returning_blank(self):
        for stack, old_id in self.each_template():
            stack.roles["MethodIntegrationRole"] = ""
            status, _, physical_id = stack.invoke("Update", properties(ProviderName="New"), properties(), old_id)
            self.assertEqual((status, physical_id), ("FAILED", old_id))

    def test_waits_for_new_iam_permission(self):
        for stack, old_id in self.each_template():
            stack.denials = 2
            status, data, _ = stack.invoke("Update", properties(ProviderName="New"), properties(), old_id)
            self.assertEqual((status, data["ExternalId"]), ("SUCCESS", "generated-id"))

    def lookup(self, stack, request_type="Create", **overrides):
        trust_properties = {
            "ClientId": "client", "ClientSecret": "secret", "MethodDomain": "example.test",
            "AWSPartition": "aws", "FallbackAccountId": "340350203523", **overrides,
        }
        return stack.invoke(request_type, trust_properties, resource="MethodTrustPrincipal")

    def test_trusts_the_principal_method_reports(self):
        for stack, _ in self.each_template():
            status, data, _ = self.lookup(stack)
            self.assertEqual((status, data), ("SUCCESS", {"Arn": "arn:aws:iam::222222222222:role/workload"}))

    def test_trusts_the_account_when_method_cannot_report_a_principal(self):
        for stack, _ in self.each_template():
            for code in (404, 405):
                stack.trust = code
                self.assertEqual(self.lookup(stack)[1], {"Arn": "arn:aws:iam::340350203523:root"})
            _, data, _ = self.lookup(stack, AWSPartition="aws-us-gov")
            self.assertEqual(data, {"Arn": "arn:aws-us-gov:iam::340350203523:root"})

    def test_trust_lookup_errors_fail_the_stack(self):
        for stack, _ in self.each_template():
            for response in (403, 500, b'""', b"{}"):
                stack.trust = response
                self.assertEqual(self.lookup(stack)[0], "FAILED")

    def test_deleting_the_trust_lookup_keeps_the_connection(self):
        for stack, _ in self.each_template():
            stack.trust = 500
            self.assertEqual(self.lookup(stack, "Delete")[0], "SUCCESS")
            self.assertEqual(list(stack.providers), [key("MethodIntegrationRole")])


if __name__ == "__main__":
    unittest.main()
